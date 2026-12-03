import 'dart:convert';
import 'dart:io';

import 'package:build_daemon/data/build_request.dart';
import 'package:build_daemon/data/build_status.dart';
import 'package:build_daemon/data/build_target_request.dart';
import 'package:jaspr_cli/src/command_runner.dart';
import 'package:jaspr_cli/src/commands/serve_command.dart';
import 'package:jaspr_cli/src/project.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../fakes/fake_build_daemon.dart';
import '../fakes/fake_io.dart';
import '../fakes/fake_project.dart';
import '../fakes/fake_server.dart';
import '../fakes/fake_socket.dart';

void main() {
  group('serve command', () {
    late JasprCommandRunner runner;
    late FakeIO io;

    setUp(() {
      io = FakeIO();
      runner = JasprCommandRunner(false, false);
    });

    tearDown(() {
      io.tearDown();
    });

    test('serves project with client mode', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerDartArgs);

        final serveResult = runner.run(['serve', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in client rendering mode.',
            '[BUILDER] Starting web compilers...',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await io.runInitialBuild(buildDaemon);

        await expectLater(
          io.serverSockets.next,
          completion(isA<FakeServerSocket>().having((s) => s.port, 'port', 8080)),
        );

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[BUILDER] Done building web assets.',
            '[LOG] Serving at http://localhost:8080',
          ]),
        );

        await io.shutdownBuildDaemon(buildDaemon);

        expect(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Stopping web compilers...',
          ]),
        );

        expect(await serveResult, equals(0));
      });
    });

    test('stops with an error when the build daemon exits without notice', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerDartArgs);

        final serveResult = runner.run(['serve', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in client rendering mode.',
            '[BUILDER] Starting web compilers...',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await io.runInitialBuild(buildDaemon);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[BUILDER] Done building web assets.',
            '[LOG] Serving at http://localhost:8080',
          ]),
        );

        // E.g. killed by another Jaspr process: no ShutdownNotification, the
        // connection just closes.
        await buildDaemon.close();

        await expectLater(
          io.stderr.queue,
          emitsInOrderWithTimeout([
            '[BUILDER] [CRITICAL] The build daemon exited unexpectedly. Please restart Jaspr.',
          ]),
        );
        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Stopping web compilers...',
          ]),
        );

        expect(await serveResult, equals(1));
      });
    });

    test('stops with an error when the build daemon exits during the initial build', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerDartArgs);

        final serveResult = runner.run(['serve', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in client rendering mode.',
            '[BUILDER] Starting web compilers...',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await expectLater(
          buildDaemon.messages,
          emitsInOrderWithTimeout([
            isA<BuildTargetRequest>(),
            isA<BuildRequest>(),
          ]),
        );

        // Gone before the first build result, without a notification.
        await buildDaemon.close();

        await expectLater(
          io.stderr.queue,
          emitsInOrderWithTimeout([
            '[BUILDER] [CRITICAL] The build daemon exited unexpectedly. Please restart Jaspr.',
          ]),
        );
        expect(await serveResult.timeout(const Duration(seconds: 10)), equals(1));
      });
    });

    test('does not report the build daemon as exited unexpectedly when stopping after a failed build', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerDartArgs);

        // Stopping the daemon closes its connection, as a real daemon process
        // that is killed would. The pid is never in use.
        when(() => io.process.run('lsof', ['-tiTCP:1234', '-sTCP:LISTEN'])).thenAnswer((_) async {
          await buildDaemon.close();
          return ProcessResult(0, 0, '2147483647\n', '');
        });

        final serveResult = runner.run(['serve', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in client rendering mode.',
            '[BUILDER] Starting web compilers...',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await expectLater(
          buildDaemon.messages,
          emitsInOrderWithTimeout([
            isA<BuildTargetRequest>(),
            isA<BuildRequest>(),
          ]),
        );
        buildDaemon.sendMessage(
          BuildResults((b) {
            b.results.add(
              DefaultBuildResult((b) {
                b.target = 'web';
                b.status = BuildStatus.failed;
              }),
            );
          }),
        );

        // Stops through the guards, like Ctrl+C.
        expect(await serveResult, equals(1));

        final errors = <String>[];
        while (await io.stderr.queue.hasNext.timeout(const Duration(milliseconds: 300), onTimeout: () => false)) {
          errors.add(await io.stderr.queue.next);
        }
        expect(errors, contains('[BUILDER] [ERROR] Could not start dev server due to build errors.'));
        expect(errors, isNot(contains(contains('exited unexpectedly'))));
      });
    });

    test('handles keyboard shortcuts (r, R, d, l)', () async {
      await io.runZoned(() async {
        io.stdin.hasTerminalOverride = true;
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerDartArgs);

        final serveResult = runner.run(['serve', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in client rendering mode.',
            '[BUILDER] Starting web compilers...',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await io.runInitialBuild(buildDaemon);

        await expectLater(
          io.serverSockets.next,
          completion(isA<FakeServerSocket>().having((s) => s.port, 'port', 8080)),
        );

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[BUILDER] Done building web assets.',
            '[LOG] Serving at http://localhost:8080',
          ]),
        );

        // Press 'r' for reload
        io.stdin.addBytes([utf8.encode('r').first]);
        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[CLIENT] Reloading...',
            '[CLIENT] Reload complete.',
          ]),
        );

        // Press 'R' for restart
        io.stdin.addBytes([utf8.encode('R').first]);
        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[CLIENT] Restarting...',
            '[CLIENT] Restart complete.',
          ]),
        );

        // Press 'd' for devtools
        io.stdin.addBytes([utf8.encode('d').first]);
        await expectLater(
          io.stdout.queue,
          emits('[LOG] DevTools not available yet.'),
        );

        // Press 'l' for launch chrome
        io.stdin.addBytes([utf8.encode('l').first]);
        await expectLater(
          io.stdout.queue,
          emits('[LOG] Launching Chrome...'),
        );

        // Press 'q' for quit
        io.stdin.addBytes([utf8.encode('q').first]);

        expect(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Stopping web compilers...',
          ]),
        );

        expect(await serveResult, equals(0));
      });
    });

    test('handles buffered shortcuts after the missing builder dependency prompt', () async {
      await io.runZoned(() async {
        io.stdin.hasTerminalOverride = true;
        io.stdoutHasTerminal = true;
        io.setupFakeProject('myapp');
        final pubspec = io.fs.file('pubspec.yaml');
        pubspec.writeAsStringSync(pubspec.readAsStringSync().replaceFirst(RegExp(r'  jaspr_builder: .*\n'), ''));
        io.stubDartSDK();
        final buildDaemon = io.setupFakeBuildDaemon();

        io.stdin.addBytes(utf8.encode('n\r\nr'));
        final serve = runner.run(['serve', '--verbose']);
        await expectLater(
          io.stdout.queue,
          emitsWithTimeout(emitsThrough(contains('Missing dependency on jaspr_builder'))),
        );
        await expectLater(io.stdout.queue, emitsWithTimeout(emitsThrough(contains('Starting initial build...'))));
        await io.runInitialBuild(buildDaemon);
        await expectLater(io.stdout.queue, emitsWithTimeout(emitsThrough(contains('Reload complete.'))));
        io.stdin.addBytes(utf8.encode('q'));
        expect(await serve, 0);
      });
    });

    test('handles keyboard shortcuts with Windows terminal mode constraints', () async {
      await io.runZoned(() async {
        io.stdin.hasTerminalOverride = true;
        io.stdin.windowsTerminalModes = true;
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerDartArgs);

        final serveResult = runner.run(['serve', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in client rendering mode.',
            '[BUILDER] Starting web compilers...',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await io.runInitialBuild(buildDaemon);

        await expectLater(
          io.serverSockets.next,
          completion(isA<FakeServerSocket>().having((s) => s.port, 'port', 8080)),
        );

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[BUILDER] Done building web assets.',
            '[LOG] Serving at http://localhost:8080',
          ]),
        );

        expect(io.stdin.echoMode, isFalse);
        expect(io.stdin.lineMode, isFalse);

        // Press 'r' for reload
        io.stdin.addBytes([utf8.encode('r').first]);
        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[CLIENT] Reloading...',
            '[CLIENT] Reload complete.',
          ]),
        );

        // Press 'q' for quit
        io.stdin.addBytes([utf8.encode('q').first]);

        expect(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Stopping web compilers...',
          ]),
        );

        expect(await serveResult, equals(0));

        expect(io.stdin.lineMode, isTrue);
        expect(io.stdin.echoMode, isTrue);
      });
    });

    test('keeps serving when stdin is a device without terminal modes', () async {
      await io.runZoned(() async {
        // `hasTerminal` is also true for other character devices, such as
        // /dev/null when the command runs without a terminal.
        io.stdin.hasTerminalOverride = true;
        io.stdin.terminalModesUnsupported = true;
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerDartArgs);

        Object? serveError;
        var serveFinished = false;
        final serveResult = runner
            .run(['serve', '--verbose'])
            .then<void>(
              (_) => serveFinished = true,
              onError: (Object error) {
                serveError = error;
                serveFinished = true;
              },
            );

        await expectLater(
          io.stdout.queue,
          emitsWithTimeout(emitsThrough('[BUILDER] Starting initial build...')),
        );
        await io.runInitialBuild(buildDaemon);
        await expectLater(
          io.stdout.queue,
          emitsWithTimeout(emitsThrough('[LOG] Serving at http://localhost:8080')),
        );
        await pumpEventQueue();

        expect(serveError, isNull);
        expect(serveFinished, isFalse, reason: 'The key shortcuts are skipped, the server keeps running.');

        await (runner.commands['serve']! as ServeCommand).stop();
        await serveResult;
        expect(serveError, isNull);
      });
    });

    test('queues reload and restart shortcuts when build is in progress', () async {
      await io.runZoned(() async {
        io.stdin.hasTerminalOverride = true;
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerDartArgs);

        final serveResult = runner.run(['serve', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in client rendering mode.',
            '[BUILDER] Starting web compilers...',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await io.runInitialBuild(buildDaemon);

        await expectLater(
          io.serverSockets.next,
          completion(isA<FakeServerSocket>().having((s) => s.port, 'port', 8080)),
        );

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[BUILDER] Done building web assets.',
            '[LOG] Serving at http://localhost:8080',
          ]),
        );

        // 1. Start a rebuild, queue reload ('r'), and complete build
        buildDaemon.sendMessage(
          BuildResults((b) {
            b.results.add(
              DefaultBuildResult((b) {
                b.target = 'web';
                b.status = BuildStatus.started;
              }),
            );
          }),
        );

        await expectLater(
          io.stdout.queue,
          emits('[BUILDER] Rebuilding web assets...'),
        );

        // Press 'r' for reload while building
        io.stdin.addBytes([utf8.encode('r').first]);
        await expectLater(
          io.stdout.queue,
          emits('[CLIENT] Build in progress. Queued reload...'),
        );

        // Pressing 'r' again informs that reload is already queued
        io.stdin.addBytes([utf8.encode('r').first]);
        await expectLater(
          io.stdout.queue,
          emits('[CLIENT] Build in progress. Reload already queued.'),
        );

        // Build finishes successfully -> executes queued reload
        buildDaemon.sendMessage(
          BuildResults((b) {
            b.results.add(
              DefaultBuildResult((b) {
                b.target = 'web';
                b.status = BuildStatus.succeeded;
              }),
            );
          }),
        );

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[BUILDER] Rebuilt web assets.',
            '[CLIENT] Reloading...',
            '[CLIENT] Reload complete.',
          ]),
        );

        // 2. Start another rebuild, queue reload then upgrade to restart ('R')
        buildDaemon.sendMessage(
          BuildResults((b) {
            b.results.add(
              DefaultBuildResult((b) {
                b.target = 'web';
                b.status = BuildStatus.started;
              }),
            );
          }),
        );

        await expectLater(
          io.stdout.queue,
          emits('[BUILDER] Rebuilding web assets...'),
        );

        // Press 'r' while building
        io.stdin.addBytes([utf8.encode('r').first]);
        await expectLater(
          io.stdout.queue,
          emits('[CLIENT] Build in progress. Queued reload...'),
        );

        // Press 'R' to upgrade to restart
        io.stdin.addBytes([utf8.encode('R').first]);
        await expectLater(
          io.stdout.queue,
          emits('[CLIENT] Build in progress. Queued restart...'),
        );

        // Press 'r' while restart is queued
        io.stdin.addBytes([utf8.encode('r').first]);
        await expectLater(
          io.stdout.queue,
          emits('[CLIENT] Build in progress. Restart already queued.'),
        );

        // Build finishes successfully -> executes queued restart
        buildDaemon.sendMessage(
          BuildResults((b) {
            b.results.add(
              DefaultBuildResult((b) {
                b.target = 'web';
                b.status = BuildStatus.succeeded;
              }),
            );
          }),
        );

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[BUILDER] Rebuilt web assets.',
            '[CLIENT] Restarting...',
            '[CLIENT] Restart complete.',
          ]),
        );

        // 3. Start a rebuild, queue reload, but build fails
        buildDaemon.sendMessage(
          BuildResults((b) {
            b.results.add(
              DefaultBuildResult((b) {
                b.target = 'web';
                b.status = BuildStatus.started;
              }),
            );
          }),
        );

        await expectLater(
          io.stdout.queue,
          emits('[BUILDER] Rebuilding web assets...'),
        );

        io.stdin.addBytes([utf8.encode('r').first]);
        await expectLater(
          io.stdout.queue,
          emits('[CLIENT] Build in progress. Queued reload...'),
        );

        // Build fails
        buildDaemon.sendMessage(
          BuildResults((b) {
            b.results.add(
              DefaultBuildResult((b) {
                b.target = 'web';
                b.status = BuildStatus.failed;
              }),
            );
          }),
        );

        await expectLater(
          io.stderr.queue,
          emits('[BUILDER] [ERROR] Failed building web assets. There is probably more output above.'),
        );
        await expectLater(
          io.stdout.queue,
          emits('[CLIENT] Build failed. Skipped queued reload.'),
        );

        // Quit
        io.stdin.addBytes([utf8.encode('q').first]);

        expect(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Stopping web compilers...',
          ]),
        );

        expect(await serveResult, equals(0));
      });
    });

    test('disables reload shortcut and warns when hot reload is not supported', () async {
      await io.runZoned(() async {
        io.stdin.hasTerminalOverride = true;
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon();

        final serveResult = runner.run(['serve', '--verbose', '--module-format=amd', '--auto=reload']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in client rendering mode.',
            '[LOG] [WARNING] The AMD module format does not support hot reload.',
            '[BUILDER] Starting web compilers...',
            '[LOG] [WARNING] Falling back to hot restart instead of hot reload.',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await io.runInitialBuild(buildDaemon);

        await expectLater(
          io.serverSockets.next,
          completion(isA<FakeServerSocket>().having((s) => s.port, 'port', 8080)),
        );

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[BUILDER] Done building web assets.',
            '[LOG] Serving at http://localhost:8080',
          ]),
        );

        // Press 'r' for reload - should be ignored
        io.stdin.addBytes([utf8.encode('r').first]);

        // Press 'R' for restart - should work
        io.stdin.addBytes([utf8.encode('R').first]);
        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[CLIENT] Restarting...',
            '[CLIENT] Restart complete.',
          ]),
        );

        // Press 'q' for quit
        io.stdin.addBytes([utf8.encode('q').first]);

        expect(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Stopping web compilers...',
          ]),
        );

        expect(await serveResult, equals(0));
      });
    });

    test('keeps changed modules for hot reload when the next build starts before the reload', () async {
      await io.runZoned(() async {
        io.stdin.hasTerminalOverride = true;
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerDartArgs);

        final serveResult = runner.run(['serve', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in client rendering mode.',
            '[BUILDER] Starting web compilers...',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await io.runInitialBuild(buildDaemon);

        final devServer = FakeProxyConnection(await io.serverSockets.next, io);
        expect(devServer.socket.port, equals(8080));

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[BUILDER] Done building web assets.',
            '[LOG] Serving at http://localhost:8080',
          ]),
        );

        void sendBuildResult(BuildStatus status, [List<Uri> changedAssets = const []]) {
          buildDaemon.sendMessage(
            BuildResults((b) {
              b.results.add(
                DefaultBuildResult((b) {
                  b.target = 'web';
                  b.status = status;
                }),
              );
              if (changedAssets.isNotEmpty) {
                b.changedAssets.addAll(changedAssets);
              }
            }),
          );
        }

        // Build #2 changes a module.
        sendBuildResult(BuildStatus.started);
        await expectLater(io.stdout.queue, emitsWithTimeout('[BUILDER] Rebuilding web assets...'));
        sendBuildResult(BuildStatus.succeeded, [Uri.parse('package:myapp/main.ddc.js')]);
        await expectLater(io.stdout.queue, emitsWithTimeout('[BUILDER] Rebuilt web assets.'));

        // Build #3 starts before any hot reload consumed the change and writes no outputs.
        sendBuildResult(BuildStatus.started);
        await expectLater(io.stdout.queue, emitsWithTimeout('[BUILDER] Rebuilding web assets...'));
        sendBuildResult(BuildStatus.succeeded);
        await expectLater(io.stdout.queue, emitsWithTimeout('[BUILDER] Rebuilt web assets.'));

        expect(
          jsonDecode(await devServer.getFakeRequest('/reloaded_sources.json')),
          equals([
            {
              'src': '/packages/myapp/main.ddc.js',
              'module': 'package:myapp/main.dart',
              'libraries': ['package:myapp/main.dart'],
            },
          ]),
        );

        // A hot reload consumes the change.
        io.stdin.addBytes([utf8.encode('r').first]);
        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[CLIENT] Reloading...',
            '[CLIENT] Reload complete.',
          ]),
        );

        expect(jsonDecode(await devServer.getFakeRequest('/reloaded_sources.json')), isEmpty);

        io.stdin.addBytes([utf8.encode('q').first]);

        expect(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Stopping web compilers...',
          ]),
        );

        expect(await serveResult, equals(0));
      });
    });

    test('serves project with server mode', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'server');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerDartArgs);
        final server = io.stubFakeServer();

        final serveResult = runner.run(['serve', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in server rendering mode.',
            '[BUILDER] Starting web compilers...',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await io.runInitialBuild(buildDaemon);

        expect(io.stdout.queue, emits('[BUILDER] Done building web assets.'));

        await expectLater(
          io.serverSockets.next,
          completion(isA<FakeServerSocket>().having((s) => s.port, 'port', int.parse(serverProxyPort))),
        );

        await io.expectServerStarted(server);

        server.exit(0);

        expect(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Stopping web compilers...',
          ]),
        );

        expect(await serveResult, equals(0));
      });
    });

    test('passes --enable-experiment on to build_runner and the server', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'server');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(
          verifyArgs: [...buildRunnerDartArgs, '--enable-experiment=primary-constructors'],
        );
        final server = io.stubFakeServer(experiments: ['primary-constructors']);

        final serveResult = runner.run(['serve', '--verbose', '--enable-experiment=primary-constructors']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in server rendering mode.',
            '[BUILDER] Starting web compilers...',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await io.runInitialBuild(buildDaemon);

        expect(io.stdout.queue, emits('[BUILDER] Done building web assets.'));

        await expectLater(
          io.serverSockets.next,
          completion(isA<FakeServerSocket>().having((s) => s.port, 'port', int.parse(serverProxyPort))),
        );

        await io.expectServerStarted(server);

        server.exit(0);

        expect(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Stopping web compilers...',
          ]),
        );

        expect(await serveResult, equals(0));
      });
    });

    test('serves project with flutter embedding', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'server', flutterEmbedding: true);
        io.stubDartSDK();
        io.stubFlutterSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerFlutterArgs);
        final server = io.stubFakeServer();

        FakeProcess? flutterProcess;
        when(
          () => io.process.start(
            'flutter',
            [
              'run',
              '--device-id=web-server',
              '-t',
              '.dart_tool/jaspr/flutter_target.dart',
              '--web-port=$flutterProxyPort',
            ],
            workingDirectory: '/root/myapp',
            runInShell: true,
          ),
        ).thenAnswer((_) async => flutterProcess = FakeProcess());

        final serveResult = runner.run(['serve', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in server rendering mode.',
            '[BUILDER] Starting web compilers...',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await io.runInitialBuild(buildDaemon);

        expect(io.stdout.queue, emits('[BUILDER] Done building web assets.'));

        await io.connectToProxy();

        expect(flutterProcess, isNotNull);

        await io.expectServerStarted(server);

        server.exit(0);

        expect(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Stopping web compilers...',
            'Stopping flutter run...',
          ]),
        );

        expect(await serveResult, equals(0));
      });
    });

    // https://github.com/schultek/jaspr/issues/999
    test('uses the precompiled DDC SDK from kernel/ddc/canary on Flutter 3.50 and later', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'server', flutterEmbedding: true);
        io.stubDartSDK();
        io.stubFlutterSDK();
        // Flutter 3.50 ships the precompiled SDKs in kernel/ddc/{stable,canary}
        // instead of kernel/{ddcLibraryBundle,amd}-canvaskit.
        io.fs.file('/fake/flutter/bin/cache/flutter_web_sdk/kernel/ddc/canary/dart_sdk.js').createSync(recursive: true);
        io.fs.file('/fake/flutter/bin/cache/flutter_web_sdk/kernel/ddc/stable/dart_sdk.js').createSync(recursive: true);

        final buildDaemon = io.setupFakeBuildDaemon(
          verifyArgs: [
            for (final arg in buildRunnerFlutterArgs)
              arg.replaceFirst('kernel/ddcLibraryBundle-canvaskit', 'kernel/ddc/canary'),
          ],
        );
        final server = io.stubFakeServer();

        FakeProcess? flutterProcess;
        when(
          () => io.process.start(
            'flutter',
            [
              'run',
              '--device-id=web-server',
              '-t',
              '.dart_tool/jaspr/flutter_target.dart',
              '--web-port=$flutterProxyPort',
            ],
            workingDirectory: '/root/myapp',
            runInShell: true,
          ),
        ).thenAnswer((_) async => flutterProcess = FakeProcess());

        final serveResult = runner.run(['serve', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in server rendering mode.',
            '[BUILDER] Starting web compilers...',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await io.runInitialBuild(buildDaemon);

        expect(io.stdout.queue, emits('[BUILDER] Done building web assets.'));

        await io.connectToProxy();

        expect(flutterProcess, isNotNull);

        await io.expectServerStarted(server);

        server.exit(0);

        expect(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Stopping web compilers...',
            'Stopping flutter run...',
          ]),
        );

        expect(await serveResult, equals(0));
      });
    });

    test('serves project with automatic port fallback when default port is in use', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        io.inUsePorts.add(8080);

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerDartArgs);

        final serveResult = runner.run(['serve', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in client rendering mode.',
            '[BUILDER] Starting web compilers...',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await io.runInitialBuild(buildDaemon);

        await expectLater(
          io.serverSockets.next,
          completion(isA<FakeServerSocket>().having((s) => s.port, 'port', 8081)),
        );

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[BUILDER] Done building web assets.',
            '[LOG] Serving at http://localhost:8081',
          ]),
        );

        await io.shutdownBuildDaemon(buildDaemon);

        expect(await serveResult, equals(0));
      });
    });

    test('serves project with automatic proxy port fallback in server mode', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'server');
        io.stubDartSDK();

        io.inUsePorts.add(int.parse(serverProxyPort));

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerDartArgs);
        final server = io.stubFakeServer(proxyPort: '5568');

        final serveResult = runner.run(['serve', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in server rendering mode.',
            '[BUILDER] Starting web compilers...',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await io.runInitialBuild(buildDaemon);

        expect(io.stdout.queue, emits('[BUILDER] Done building web assets.'));

        await expectLater(
          io.serverSockets.next,
          completion(isA<FakeServerSocket>().having((s) => s.port, 'port', 5568)),
        );

        await io.expectServerStarted(server);

        server.exit(0);

        expect(await serveResult, equals(0));
      });
    });

    test('serves the proxy on explicit --port with --skip-server', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'server');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerDartArgs);

        final serveResult = runner.run(['serve', '--verbose', '--skip-server', '--port', '5600']);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            'Starting myapp in server rendering mode.',
            '[BUILDER] Starting web compilers...',
            '[BUILDER] Connecting to the build daemon...',
            '[BUILDER] Starting initial build...',
          ]),
        );

        await io.runInitialBuild(buildDaemon);

        await expectLater(
          io.serverSockets.next,
          completion(isA<FakeServerSocket>().having((s) => s.port, 'port', 5600)),
        );

        await expectLater(io.stdout.queue, emitsThrough(contains('JASPR_PROXY_PORT=5600')));

        await io.shutdownBuildDaemon(buildDaemon);

        expect(await serveResult, equals(0));
      });
    });

    test('serves the proxy on the default proxy port with --skip-server and no --port', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'server');
        io.stubDartSDK();

        io.inUsePorts.add(8080);

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerDartArgs);

        final serveResult = runner.run(['serve', '--verbose', '--skip-server']);

        await io.runInitialBuild(buildDaemon);

        await expectLater(
          io.serverSockets.next,
          completion(isA<FakeServerSocket>().having((s) => s.port, 'port', int.parse(serverProxyPort))),
        );

        await expectLater(io.stdout.queue, emitsThrough(contains('JASPR_PROXY_PORT=$serverProxyPort')));

        await io.shutdownBuildDaemon(buildDaemon);

        expect(await serveResult, equals(0));
      });
    });

    test('fails when explicit --port is in use with --skip-server', () async {
      await io.runZoned(() async {
        final stderr = io.stderr.queue;
        io.setupFakeProject('myapp', mode: 'server');
        io.stubDartSDK();

        io.inUsePorts.add(5600);

        final serveResult = runner.run(['serve', '--skip-server', '--port', '5600']);

        await expectLater(
          stderr,
          emitsThrough('[LOG] [ERROR] Port 5600 is already in use.'),
        );

        expect(await serveResult, equals(1));
      });
    });

    test('fails when explicit --port is in use', () async {
      await io.runZoned(() async {
        final stderr = io.stderr.queue;
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        io.inUsePorts.add(3000);

        final serveResult = runner.run(['serve', '--port', '3000']);

        await expectLater(
          stderr,
          emitsThrough('[LOG] [ERROR] Port 3000 is already in use.'),
        );

        expect(await serveResult, equals(1));
      });
    });

    test('fails when explicit --port is invalid or out of range', () async {
      await io.runZoned(() async {
        final stderr = io.stderr.queue;
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        final serveResult = runner.run(['serve', '--port', '0']);

        await expectLater(
          stderr,
          emitsThrough('[LOG] [ERROR] Invalid port "0". Must be a number between 1 and 65535.'),
        );

        expect(await serveResult, equals(1));
      });
    });
  });
}

const buildRunnerDartArgs = [
  '--verbose',
  '--define=build_web_compilers:ddc=generate-full-dill=true',
  '--define=build_web_compilers:entrypoint=compiler=dartdevc',
  '--define=build_web_compilers:ddc=ddc-library-bundle=true',
  '--define=build_web_compilers:sdk_js=ddc-library-bundle=true',
  '--define=build_web_compilers:entrypoint=ddc-library-bundle=true',
  '--define=build_web_compilers:entrypoint_marker=ddc-library-bundle=true',
  '--define=build_web_compilers:sdk_js=web-hot-reload=true',
  '--define=build_web_compilers:entrypoint=web-hot-reload=true',
  '--define=build_web_compilers:entrypoint_marker=web-hot-reload=true',
  '--define=build_web_compilers:ddc=web-hot-reload=true',
  '--define=build_web_compilers:ddc_modules=web-hot-reload=true',
  '--define=build_web_compilers:ddc=environment={"jaspr.flags.verbose":false}',
];

const buildRunnerFlutterArgs = [
  '--verbose',
  '--define=build_web_compilers:ddc=generate-full-dill=true',
  '--define=build_web_compilers:entrypoint=compiler=dartdevc',
  '--define=build_web_compilers:ddc=ddc-library-bundle=true',
  '--define=build_web_compilers:sdk_js=ddc-library-bundle=true',
  '--define=build_web_compilers:entrypoint=ddc-library-bundle=true',
  '--define=build_web_compilers:entrypoint_marker=ddc-library-bundle=true',
  '--define=build_web_compilers:sdk_js=web-hot-reload=true',
  '--define=build_web_compilers:entrypoint=web-hot-reload=true',
  '--define=build_web_compilers:entrypoint_marker=web-hot-reload=true',
  '--define=build_web_compilers:ddc=web-hot-reload=true',
  '--define=build_web_compilers:ddc_modules=web-hot-reload=true',
  '--define=build_web_compilers:ddc=environment={"jaspr.flags.verbose":false,"dart.vm.product":"false","FLUTTER_WEB_USE_SKWASM":"false","FLUTTER_WEB_USE_SKIA":"true"}',
  '--define=build_web_compilers:entrypoint=use-ui-libraries=true',
  '--define=build_web_compilers:entrypoint_marker=use-ui-libraries=true',
  '--define=build_web_compilers:ddc=use-ui-libraries=true',
  '--define=build_web_compilers:ddc_modules=use-ui-libraries=true',
  '--define=build_web_compilers:dart2js_modules=use-ui-libraries=true',
  '--define=build_web_compilers:dart2wasm_modules=use-ui-libraries=true',
  '--define=build_web_compilers:entrypoint=libraries-path="/fake/flutter/bin/cache/flutter_web_sdk/libraries.json"',
  '--define=build_web_compilers:entrypoint=unsafe-allow-unsupported-modules=true',
  '--define=build_web_compilers:sdk_js=use-prebuilt-sdk-from-path="/fake/flutter/bin/cache/flutter_web_sdk/kernel/ddcLibraryBundle-canvaskit"',
  '--define=build_web_compilers:ddc=ddc-kernel-path="kernel/ddc_outline.dill"',
  '--define=build_web_compilers:ddc=libraries-path="/fake/flutter/bin/cache/flutter_web_sdk/libraries.json"',
  '--define=build_web_compilers:ddc=platform-sdk="/fake/flutter/bin/cache/flutter_web_sdk"',
];

extension FakeServerIO on FakeIO {
  FakeProcess stubFakeServer({
    String port = '8080',
    String proxyPort = '5567',
    List<String> experiments = const [],
  }) {
    final serverProcess = FakeProcess();

    when(
      () => process.start(
        '/fake/bin/dart',
        [
          'run',
          '--enable-vm-service',
          '--enable-asserts',
          '-Djaspr.flags.verbose=false',
          for (final experiment in experiments) '--enable-experiment=$experiment',
          '/root/myapp/.dart_tool/jaspr/server_target.dart',
        ],
        workingDirectory: '/root/myapp',
        environment: {'PORT': port, 'JASPR_PROXY_PORT': proxyPort},
      ),
    ).thenAnswer((_) async => serverProcess);

    int n = 0;
    final intPort = int.parse(port);
    when(() => sockets.connect('localhost', intPort)).thenAnswer((_) async {
      if (n == 0) {
        n++;
        throw SocketException.closed();
      }
      return FakeSocket(InternetAddress.anyIPv4, intPort);
    });

    return serverProcess;
  }

  Future<void> expectServerStarted(FakeProcess server, {String port = '8080'}) async {
    await expectLater(
      this.stdout.queue,
      emitsInOrderWithTimeout([
        '[SERVER] Starting server...',
        '[SERVER] Using server entry point: lib/main.server.dart',
      ]),
    );

    expect(fs.file('.dart_tool/jaspr/server_target.dart').existsSync(), isTrue);

    await expectLater(this.stdout.queue, emits('[SERVER] Server started and listening on http://localhost:$port'));

    server.writeStdout('Fake server running.');

    await expectLater(this.stdout.queue, emits('[SERVER] Fake server running.'));
  }
}
