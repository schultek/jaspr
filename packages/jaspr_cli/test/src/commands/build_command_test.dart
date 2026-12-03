import 'dart:convert';
import 'dart:io';

import 'package:jaspr_cli/src/command_runner.dart';
import 'package:jaspr_cli/src/project.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../fakes/fake_build_daemon.dart';
import '../fakes/fake_io.dart';
import '../fakes/fake_project.dart';
import '../fakes/fake_server.dart';

void main() {
  group('build command', () {
    late JasprCommandRunner runner;
    late FakeIO io;

    setUp(() {
      io = FakeIO();
      runner = JasprCommandRunner(false, false);
    });

    tearDown(() {
      io.tearDown();
    });

    test('builds project with client mode', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerBuildArgs);
        final buildResult = runner.run(['build', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emitsWithTimeout('Building myapp in client rendering mode.'),
        );

        await io.runReleaseBuild(buildDaemon);

        await expectLater(
          io.stdout.queue,
          emitsWithTimeout(emitsThrough(contains('Completed building'))),
        );

        expect(await buildResult, equals(0));
      });
    });

    test('builds project with server mode', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'server');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerBuildArgs);

        final serverProcess = FakeProcess();
        when(
          () => io.process.start(
            '/fake/bin/dart',
            any(that: containsAllInOrder(['compile', 'exe'])),
            workingDirectory: '/root/myapp',
          ),
        ).thenAnswer((inv) async {
          expect(
            inv.positionalArguments[1],
            equals(['compile', 'exe', 'lib/main.server.dart', '-o', './build/jaspr/app', '-Djaspr.flags.release=true']),
          );

          return serverProcess;
        });

        final buildResult = runner.run(['build', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emits('Building myapp in server rendering mode.'),
        );

        await io.runReleaseBuild(buildDaemon);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[SERVER] Building server app...',
            'Compiling server executable.',
          ]),
        );

        serverProcess.exit(0);

        await expectLater(io.stdout.queue, emitsThrough(contains('Completed building')));

        expect(await buildResult, equals(0));
      });
    });

    test('passes --enable-experiment on to build_runner and the server compile', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'server');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(
          verifyArgs: [...buildRunnerBuildArgs, '--enable-experiment=primary-constructors'],
        );

        final serverProcess = FakeProcess();
        when(
          () => io.process.start(
            '/fake/bin/dart',
            any(that: containsAllInOrder(['compile', 'exe'])),
            workingDirectory: '/root/myapp',
          ),
        ).thenAnswer((inv) async {
          expect(
            inv.positionalArguments[1],
            equals([
              'compile',
              'exe',
              '--enable-experiment=primary-constructors',
              'lib/main.server.dart',
              '-o',
              './build/jaspr/app',
              '-Djaspr.flags.release=true',
            ]),
          );

          return serverProcess;
        });

        final buildResult = runner.run(['build', '--verbose', '--enable-experiment=primary-constructors']);

        await expectLater(
          io.stdout.queue,
          emits('Building myapp in server rendering mode.'),
        );

        await io.runReleaseBuild(buildDaemon);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[SERVER] Building server app...',
            'Compiling server executable.',
          ]),
        );

        serverProcess.exit(0);

        await expectLater(io.stdout.queue, emitsThrough(contains('Completed building')));

        expect(await buildResult, equals(0));
      });
    });

    test('builds project with static mode', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'static');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerBuildArgs);

        FakeProcess? serverProcess;
        when(
          () => io.process.start(
            '/fake/bin/dart',
            any(that: contains('-Djaspr.flags.generate=true')),
            workingDirectory: '/root/myapp',
            environment: any(named: 'environment'),
          ),
        ).thenAnswer((inv) async {
          expect(
            inv.positionalArguments[1],
            equals([
              'run',
              '--enable-asserts',
              '-Djaspr.flags.release=true',
              '-Djaspr.flags.generate=true',
              '-Djaspr.dev.web=build/jaspr',
              'lib/main.server.dart',
            ]),
          );
          expect(
            inv.namedArguments[#environment],
            equals({'PORT': '8080', 'JASPR_PROXY_PORT': serverProxyPort}),
          );

          return serverProcess = FakeProcess();
        });

        final buildResult = runner.run(['build', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emits('Building myapp in static rendering mode.'),
        );

        await io.runReleaseBuild(buildDaemon);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[SERVER] Preparing server for static rendering...',
            '[SERVER] Starting server for static rendering...',
          ]),
        );

        expect(serverProcess, isNotNull);

        final proxyConnection = await io.connectToProxy();

        final fakeServer = io.setupFakeServer(8080);

        fakeServer.onRequest('/abc', (request) async {
          request.response.write('FAKE HTML RESPONSE');
          await request.response.close();
        });

        await proxyConnection.sendFakeRequest(r'$jasprMessageHandler', jsonEncode({'route': '/abc'}));

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[SERVER] Server started',
            '',
            'Generating pages:',
            '(1/1) Generating "/abc" ...',
          ]),
        );

        expect(io.fs.file('/root/myapp/build/jaspr/abc/index.html').existsSync(), isTrue);
        expect(io.fs.file('/root/myapp/build/jaspr/abc/index.html').readAsStringSync(), equals('FAKE HTML RESPONSE'));

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            emitsThrough('Stopping server...'),
            emitsThrough(contains('Completed building')),
          ]),
        );

        expect(await buildResult, equals(0));
      });
    });

    test('builds static project with custom port', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'static');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerBuildArgs);

        FakeProcess? serverProcess;
        when(
          () => io.process.start(
            '/fake/bin/dart',
            any(that: contains('-Djaspr.flags.generate=true')),
            workingDirectory: '/root/myapp',
            environment: any(named: 'environment'),
          ),
        ).thenAnswer((inv) async {
          expect(
            inv.namedArguments[#environment],
            equals({'PORT': '8181', 'JASPR_PROXY_PORT': serverProxyPort}),
          );

          return serverProcess = FakeProcess();
        });

        final buildResult = runner.run(['build', '--port', '8181', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emits('Building myapp in static rendering mode.'),
        );

        await io.runReleaseBuild(buildDaemon);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[SERVER] Preparing server for static rendering...',
            '[SERVER] Starting server for static rendering...',
          ]),
        );

        expect(serverProcess, isNotNull);

        final proxyConnection = await io.connectToProxy();

        final fakeServer = io.setupFakeServer(8181);

        fakeServer.onRequest('/abc', (request) async {
          request.response.write('FAKE HTML RESPONSE');
          await request.response.close();
        });

        await proxyConnection.sendFakeRequest(r'$jasprMessageHandler', jsonEncode({'route': '/abc'}));

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[SERVER] Server started',
            '',
            'Generating pages:',
            '(1/1) Generating "/abc" ...',
          ]),
        );

        expect(io.fs.file('/root/myapp/build/jaspr/abc/index.html').existsSync(), isTrue);
        expect(io.fs.file('/root/myapp/build/jaspr/abc/index.html').readAsStringSync(), equals('FAKE HTML RESPONSE'));

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            emitsThrough('Stopping server...'),
            emitsThrough(contains('Completed building')),
          ]),
        );

        expect(await buildResult, equals(0));
      });
    });

    test('fails when explicit --port is invalid or out of range', () async {
      await io.runZoned(() async {
        final stderr = io.stderr.queue;
        io.setupFakeProject('myapp', mode: 'static');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerBuildArgs);
        final buildResult = runner.run(['build', '--port', '0', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emits('Building myapp in static rendering mode.'),
        );

        await io.runReleaseBuild(buildDaemon);

        await expectLater(
          stderr,
          emitsThrough('[LOG] [ERROR] Invalid port "0". Must be a number between 1 and 65535.'),
        );

        expect(await buildResult, equals(1));
      });
    });

    // https://github.com/schultek/jaspr/issues/999
    test('uses the precompiled DDC SDK from kernel/ddc/stable on Flutter 3.50 and later', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'client', flutterEmbedding: true);
        io.stubDartSDK();
        io.stubFlutterSDK();
        // Flutter 3.50 ships the precompiled SDKs in kernel/ddc/{stable,canary}
        // instead of kernel/{amd,ddcLibraryBundle}-canvaskit.
        io.fs.file('/fake/flutter/bin/cache/flutter_web_sdk/kernel/ddc/canary/dart_sdk.js').createSync(recursive: true);
        io.fs.file('/fake/flutter/bin/cache/flutter_web_sdk/kernel/ddc/stable/dart_sdk.js').createSync(recursive: true);

        final buildDaemon = io.setupFakeBuildDaemon(
          verifyArgs: [
            for (final arg in buildRunnerFlutterBuildArgs)
              arg.replaceFirst('kernel/amd-canvaskit', 'kernel/ddc/stable'),
          ],
        );

        final buildResult = runner.run(['build', '--verbose']);

        await expectLater(io.stdout.queue, emits('Building myapp in client rendering mode.'));

        when(
          () => io.process.start(
            'flutter',
            [
              'build',
              'web',
              '-t',
              '.dart_tool/jaspr/flutter_target.dart',
              '--no-wasm-dry-run',
              '--no-tree-shake-icons',
              '--output=build/flutter',
            ],
            workingDirectory: '/root/myapp',
            runInShell: true,
          ),
        ).thenAnswer((_) async => FakeProcess.sync());

        await io.runReleaseBuild(buildDaemon);

        await expectLater(io.stdout.queue, emitsThrough(contains('Completed building')));

        expect(await buildResult, equals(0));
      });
    });

    test('builds project with flutter embedding', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'client', flutterEmbedding: true);
        io.stubDartSDK();
        io.stubFlutterSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerFlutterBuildArgs);

        final buildResult = runner.run(['build', '--verbose']);

        await expectLater(io.stdout.queue, emits('Building myapp in client rendering mode.'));

        expect(io.fs.file('/root/myapp/web/index.html').existsSync(), isTrue);

        when(
          () => io.process.start(
            'flutter',
            [
              'build',
              'web',
              '-t',
              '.dart_tool/jaspr/flutter_target.dart',
              '--no-wasm-dry-run',
              '--no-tree-shake-icons',
              '--output=build/flutter',
            ],
            workingDirectory: '/root/myapp',
            runInShell: true,
          ),
        ).thenAnswer((_) async {
          io.fs.file('/root/myapp/build/flutter/flutter_bootstrap.js')
            ..createSync(recursive: true)
            ..writeAsStringSync('FAKE FLUTTER BOOTSTRAP');
          io.fs.file('/root/myapp/build/flutter/canvaskit/canvaskit.js')
            ..createSync(recursive: true)
            ..writeAsStringSync('FAKE FLUTTER CANVASKIT');
          return FakeProcess.sync();
        });

        await io.runReleaseBuild(buildDaemon);

        await expectLater(io.stdout.queue, emitsThrough(contains('Completed building')));

        expect(io.fs.file('/root/myapp/build/jaspr/flutter_bootstrap.js').existsSync(), isTrue);
        expect(
          io.fs.file('/root/myapp/build/jaspr/flutter_bootstrap.js').readAsStringSync(),
          equals('FAKE FLUTTER BOOTSTRAP'),
        );
        expect(io.fs.file('/root/myapp/build/jaspr/canvaskit/canvaskit.js').existsSync(), isTrue);
        expect(
          io.fs.file('/root/myapp/build/jaspr/canvaskit/canvaskit.js').readAsStringSync(),
          equals('FAKE FLUTTER CANVASKIT'),
        );

        expect(io.fs.file('/root/myapp/web/index.html').existsSync(), isFalse);

        expect(await buildResult, equals(0));
      });
    });

    test('builds project with sitemap', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'static');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon();

        FakeProcess? serverProcess;
        when(
          () => io.process.start(
            '/fake/bin/dart',
            any(that: contains('-Djaspr.flags.generate=true')),
            workingDirectory: '/root/myapp',
            environment: any(named: 'environment'),
          ),
        ).thenAnswer((inv) async {
          return serverProcess = FakeProcess();
        });

        final buildResult = runner.run(['build', '--sitemap-domain=example.com', '--verbose']);

        await expectLater(
          io.stdout.queue,
          emits('Building myapp in static rendering mode.'),
        );

        await io.runReleaseBuild(buildDaemon);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[SERVER] Preparing server for static rendering...',
            '[SERVER] Starting server for static rendering...',
          ]),
        );

        expect(serverProcess, isNotNull);

        final proxyConnection = await io.connectToProxy();

        final fakeServer = io.setupFakeServer(8080);

        fakeServer.onRequest('/abc', (request) async {
          request.response.write('FAKE HTML RESPONSE');
          await request.response.close();
        });
        const route = "/terms&what's-new";
        fakeServer.onRequest(route, (request) async {
          request.response.headers.set(
            'jaspr-sitemap-data',
            jsonEncode({
              'lastmod': '2026-01-01T12:34:56.789Z',
              'changefreq': 'daily',
            }),
          );
          request.response.write('FAKE HTML RESPONSE 2');
          await request.response.close();
        });

        await proxyConnection.sendFakeRequest(
          r'$jasprMessageHandler',
          jsonEncode({'route': '/abc', 'lastmod': '2026-01-02T12:34:56.789Z', 'changefreq': 'weekly', 'priority': 0.7}),
        );
        await proxyConnection.sendFakeRequest(r'$jasprMessageHandler', jsonEncode({'route': route}));

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[SERVER] Server started',
            '',
            'Generating pages:',
            '(1/1) Generating "/abc" ...',
            '(2/2) Generating "$route" ...',
            'Stopping server...',
            '[LOG] Generating sitemap.xml...',
          ]),
        );

        expect(io.fs.file('/root/myapp/build/jaspr/abc/index.html').existsSync(), isTrue);
        expect(io.fs.file('/root/myapp/build/jaspr/abc/index.html').readAsStringSync(), equals('FAKE HTML RESPONSE'));

        expect(io.fs.file('/root/myapp/build/jaspr$route/index.html').existsSync(), isTrue);
        expect(
          io.fs.file('/root/myapp/build/jaspr$route/index.html').readAsStringSync(),
          equals('FAKE HTML RESPONSE 2'),
        );

        expect(io.fs.file('/root/myapp/build/jaspr/sitemap.xml').existsSync(), isTrue);
        expect(
          io.fs.file('/root/myapp/build/jaspr/sitemap.xml').readAsStringSync(),
          equals(
            '<?xml version="1.0" encoding="UTF-8"?>\n'
            '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
            '  <url>\n'
            '    <loc>https://example.com/abc</loc>\n'
            '    <lastmod>2026-01-02T12:34:56Z</lastmod>\n'
            '    <changefreq>weekly</changefreq>\n'
            '    <priority>0.7</priority>\n'
            '  </url>\n'
            '  <url>\n'
            '    <loc>https://example.com/terms&amp;what&#39;s-new</loc>\n'
            '    <lastmod>2026-01-01T12:34:56Z</lastmod>\n'
            '    <changefreq>daily</changefreq>\n'
            '  </url>\n'
            '</urlset>\n'
            '',
          ),
        );

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            emitsThrough(contains('Completed building')),
          ]),
        );

        expect(await buildResult, equals(0));
      });
    });

    test('builds project with standalone css', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerBuildArgs);

        final buildResult = runner.run(['build', '--verbose']);

        await expectLater(io.stdout.queue, emits('Building myapp in client rendering mode.'));

        final runnerFilePath = '.dart_tool/build/generated/myapp/lib/main.client.styles.dart';
        io.fs.file('/root/myapp/$runnerFilePath')
          ..createSync(recursive: true)
          ..writeAsStringSync('void main() {}');

        final cssContent = 'body { color: red; }';

        when(
          () => io.process.run(
            '/fake/bin/dart',
            any(that: containsAllInOrder(['run', '/root/myapp/.dart_tool/jaspr/css/css_runner.dart'])),
          ),
        ).thenAnswer((inv) async {
          return ProcessResult(
            0,
            0,
            '{"event": "css", "file": "main.css", "data": {"css": "$cssContent"}}',
            '',
          );
        });

        await io.runReleaseBuild(buildDaemon);

        await expectLater(
          io.stdout.queue,
          emitsInOrderWithTimeout([
            '[STYLES] Generated main.css',
            emitsThrough(contains('Completed building myapp')),
          ]),
        );

        final tempOutputPath = '/root/myapp/.dart_tool/jaspr/generated/main.css';
        final buildOutputPath = '/root/myapp/build/jaspr/main.css';

        expect(io.fs.file(tempOutputPath).existsSync(), isTrue);
        expect(io.fs.file(tempOutputPath).readAsStringSync(), equals(cssContent));
        expect(io.fs.file(buildOutputPath).existsSync(), isTrue);
        expect(io.fs.file(buildOutputPath).readAsStringSync(), equals(cssContent));

        expect(await buildResult, equals(0));
      });
    });

    test('removes the files of build_runner and of build-only packages from the output', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: buildRunnerBuildArgs);
        final buildResult = runner.run(['build', '--verbose']);

        await expectLater(io.stdout.queue, emitsWithTimeout('Building myapp in client rendering mode.'));

        io.fs.file('/root/myapp/web/models/user.dart').createSync(recursive: true);

        const siteFiles = [
          'index.html',
          'main.client.dart.js',
          // No library in web/ that this could be the module of.
          'data/users.codec.json',
          'packages/codemirror/codemirror.js',
          'packages/myapp/data/styles.json',
          // A bundle of jaspr_builder is only at the root of a package.
          'packages/myapp/data/styles.bundle.json',
          // Only in the output with --include-source-maps.
          'packages/vm_service/src/vm_service.dart',
        ];
        const buildFiles = [
          '.build.manifest',
          '.dart_tool/package_config.json',
          'models/user.codec.json',
          'models/user.imports.json',
          r'packages/$sdk/dev_compiler/amd/require.js',
          'packages/analyzer/fix_data.yaml',
          'packages/build_runner/src/commands/serve/live_reload_client.js',
          'packages/build_web_compilers/src/dev_compiler_stack_trace/stack_trace_mapper.dart.js',
          'packages/dwds/src/injected/client.js',
          'packages/vm_service/src/vm_service.md',
          'packages/myapp/clients.bundle.json',
          'packages/myapp/styles.bundle.json',
          'packages/myapp/codec.bundle.json',
          'packages/myapp/components/counter.client.module.json',
          'packages/myapp/components/counter.styles.json',
          'packages/myapp/models/user.codec.json',
          'packages/myapp/models/user.imports.json',
          'packages/jaspr_content/components/tabs.styles.json',
        ];

        await io.runReleaseBuild(
          buildDaemon,
          writeOutput: () {
            for (final file in [...siteFiles, ...buildFiles]) {
              io.fs.file('/root/myapp/build/jaspr/$file').createSync(recursive: true);
            }
          },
        );

        await expectLater(io.stdout.queue, emitsWithTimeout(emitsThrough(contains('Completed building'))));
        expect(await buildResult, equals(0));

        final output = io.fs.directory('/root/myapp/build/jaspr');
        final entities = output.listSync(recursive: true);
        String relative(FileSystemEntity entity) => p.relative(entity.path, from: output.path);

        expect(entities.whereType<File>().map(relative), unorderedEquals(siteFiles));
        // No directory is left behind empty.
        expect(
          entities.whereType<Directory>().map(relative),
          unorderedEquals([
            'data',
            'packages',
            'packages/codemirror',
            'packages/myapp',
            'packages/myapp/data',
            'packages/vm_service',
            'packages/vm_service/src',
          ]),
        );
      });
    });

    test('keeps the files of build-only packages without managed build options', () async {
      await io.runZoned(() async {
        io.setupFakeProject('myapp', mode: 'client');
        io.stubDartSDK();

        final buildDaemon = io.setupFakeBuildDaemon(verifyArgs: ['--release', '--verbose']);
        final buildResult = runner.run(['build', '--verbose', '--no-managed-build-options']);

        await expectLater(io.stdout.queue, emitsWithTimeout('Building myapp in client rendering mode.'));

        // What a project gets that sets DDC as the compiler of its release build.
        const siteFiles = [
          'index.html',
          'main.client.dart.js',
          'main.client.dart.bootstrap.js',
          'packages/build_web_compilers/src/dev_compiler/dart_sdk.js',
          'packages/build_web_compilers/src/dev_compiler/require.js',
          'packages/vm_service/vm_service.ddc.js',
        ];
        const buildFiles = [
          '.build.manifest',
          '.dart_tool/package_config.json',
          'packages/myapp/clients.bundle.json',
          'packages/myapp/components/counter.client.module.json',
        ];

        await io.runReleaseBuild(
          buildDaemon,
          writeOutput: () {
            for (final file in [...siteFiles, ...buildFiles]) {
              io.fs.file('/root/myapp/build/jaspr/$file').createSync(recursive: true);
            }
          },
        );

        await expectLater(io.stdout.queue, emitsWithTimeout(emitsThrough(contains('Completed building'))));
        expect(await buildResult, equals(0));

        final output = io.fs.directory('/root/myapp/build/jaspr');
        final files = output.listSync(recursive: true).whereType<File>();

        expect(files.map((file) => p.relative(file.path, from: output.path)), unorderedEquals(siteFiles));
      });
    });
  });
}

const buildRunnerBuildArgs = [
  '--release',
  '--verbose',
  '--define=build_web_compilers:entrypoint=compiler=dart2js',
  '--define=build_web_compilers:entrypoint=dart2js_args=["-Djaspr.flags.release=true","-O2"]',
];

const buildRunnerFlutterBuildArgs = [
  '--release',
  '--verbose',
  '--define=build_web_compilers:entrypoint=compiler=dart2js',
  '--define=build_web_compilers:entrypoint=dart2js_args=["-Djaspr.flags.release=true","-O2","-Ddart.vm.product=true","-DFLUTTER_WEB_USE_SKWASM=false","-DFLUTTER_WEB_USE_SKIA=true"]',
  '--define=build_web_compilers:entrypoint=use-ui-libraries=true',
  '--define=build_web_compilers:entrypoint_marker=use-ui-libraries=true',
  '--define=build_web_compilers:ddc=use-ui-libraries=true',
  '--define=build_web_compilers:ddc_modules=use-ui-libraries=true',
  '--define=build_web_compilers:dart2js_modules=use-ui-libraries=true',
  '--define=build_web_compilers:dart2wasm_modules=use-ui-libraries=true',
  '--define=build_web_compilers:entrypoint=libraries-path="/fake/flutter/bin/cache/flutter_web_sdk/libraries.json"',
  '--define=build_web_compilers:entrypoint=unsafe-allow-unsupported-modules=true',
  '--define=build_web_compilers:sdk_js=use-prebuilt-sdk-from-path="/fake/flutter/bin/cache/flutter_web_sdk/kernel/amd-canvaskit"',
];
