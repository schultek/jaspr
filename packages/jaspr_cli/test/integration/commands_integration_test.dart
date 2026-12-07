// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:jaspr_cli/src/command_runner.dart';
import 'package:jaspr_cli/src/commands/base_command.dart';
import 'package:jaspr_cli/src/commands/create_command.dart';
import 'package:jaspr_cli/src/commands/serve_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'utils.dart';
import 'variants.dart';

void main() {
  group('commands', () {
    final dirs = setupTempDirs();
    final runner = setupRunner();

    for (final variant in allVariants) {
      test(variant.name, tags: ['cli-integration-test', variant.tag], () async {
        await runner.run('create --no-pub-get --no-skills -v ${variant.options} myapp', dir: dirs.root);

        for (final f in variant.files) {
          expect(File(p.join(dirs.app().path, f.$1)), f.$2, reason: f.$1);
        }

        // Override jaspr dependencies from path.
        await bootstrap(variant, dirs.root());

        // Pass a free port: without one, `serve` moves on to another port when 8080 is taken.
        final socket = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
        final port = socket.port;
        await socket.close();

        var serveExited = false;
        final serveResult = runner
            .run('serve -v --port $port', dir: dirs.app, checkExitCode: false)
            .whenComplete(() => serveExited = true);

        // Wait until server is started.
        await Future<void>.delayed(Duration(seconds: 10));
        while (true) {
          // Another process can take the port after the socket above is closed, then `serve` exits.
          if (serveExited) {
            fail('`jaspr serve` exited with code ${await serveResult} before the server on port $port responded.');
          }
          try {
            await http.head(Uri.parse('http://localhost:$port'));
            break;
          } on SocketException catch (_) {}
          await Future<void>.delayed(Duration(seconds: 5));
        }

        final paths = variant.resources;
        for (final path in paths) {
          await expectLater(
            http.get(Uri.parse(p.url.join('http://localhost:$port', path))).then((r) {
              print("Fetched '$path' -> ${r.statusCode}");

              return r;
            }),
            completion(predicate((http.Response r) => r.statusCode == 200)),
          );
        }

        // Wait for the server to be stopped.
        await runner.runner.commands.values.whereType<ServeCommand>().firstOrNull?.stop();
        await serveResult;
        await Future<void>.delayed(Duration(seconds: 5));

        await runner.run('build -v', dir: dirs.app);

        var outputPath = p.join(dirs.app().path, 'build', 'jaspr');
        if (variant.mode == RenderingMode.server) {
          outputPath = p.join(outputPath, 'web');
        }

        for (final f in variant.outputs) {
          expect(File(p.join(outputPath, f.$1)), f.$2, reason: f.$1);
        }
      });
    }
  });
}

Future<void> bootstrap(
  TestVariant variant,
  Directory dir, {
  bool standaloneStyles = false,
  Map<String, dynamic>? packageOverrides,
}) async {
  final jasprDir = (Process.runSync('git', ['rev-parse', '--show-toplevel'], runInShell: true).stdout as String).trim();

  final overrides = File(p.join(dir.path, 'myapp', 'pubspec_overrides.yaml'));
  overrides.createSync();
  overrides.writeAsString(
    jsonEncode({
      'dependency_overrides': {
        ...?packageOverrides,
        'jaspr': {'path': p.join(jasprDir, 'packages', 'jaspr')},
        'jaspr_builder': {'path': p.join(jasprDir, 'packages', 'jaspr_builder')},
        'jaspr_lints': {'path': p.join(jasprDir, 'packages', 'jaspr_lints')},
        for (final package in variant.packages) p.basename(package): {'path': p.join(jasprDir, package)},
      },
    }),
  );

  if (standaloneStyles) {
    final pubspec = File(p.join(dir.path, 'myapp', 'pubspec.yaml'));
    final jasprOptions = 'jaspr:\n  mode: ${variant.mode.name}';
    pubspec.writeAsStringSync(
      pubspec.readAsStringSync().replaceFirst(jasprOptions, '$jasprOptions\n  styles: standalone'),
    );
  }

  await run('dart pub get', dir: Directory(p.join(dir.path, 'myapp')));
}

TestRunner setupRunner() {
  final TestRunner runner = TestRunner();

  setUp(() {
    runner.setup();
  });

  tearDown(() async {
    await [
      for (final command in runner.runner.commands.values)
        if (command is BaseCommand) command.stop(),
    ].wait;
  });

  return runner;
}

class TestRunner {
  late JasprCommandRunner runner;

  Future<int?> run(String command, {Directory Function()? dir, bool checkExitCode = true}) async {
    return await IOOverrides.runZoned(
      getCurrentDirectory: dir,
      () async {
        final res = await runner.run(command.split(' '));
        if (checkExitCode) {
          expect(res, equals(0));
        }
        return res;
      },
    );
  }

  void setup() {
    runner = JasprCommandRunner(true, false);
  }
}
