import 'dart:io';

import 'package:jaspr_cli/src/command_runner.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../fakes/fake_io.dart';
import '../fakes/fake_project.dart';

void main() {
  late String cliSdkConstraint;
  late Map<String, String> workspaceVersions;

  setUpAll(() {
    cliSdkConstraint = _sdkConstraintFromPubspec(File('pubspec.yaml').readAsStringSync());
    workspaceVersions = {
      for (final package in ['jaspr_router', 'jaspr_content', 'jaspr_flutter_embed', 'jaspr_lints'])
        package: (loadYaml(File('../$package/pubspec.yaml').readAsStringSync()) as YamlMap)['version'] as String,
    };
    registerFallbackValue(ProcessStartMode.normal);
  });

  group('create command', () {
    late JasprCommandRunner runner;
    late FakeIO io;

    setUp(() {
      io = FakeIO();
      runner = JasprCommandRunner(true, false);
    });

    test('creates project with client mode', () async {
      await io.runZoned(() async {
        io.stubDartSDK();
        when(
          () => io.process.start('/fake/bin/dart', ['pub', 'get'], workingDirectory: '/root/myapp'),
        ).thenAnswer((_) async => FakeProcess.sync());

        final result = await runner.run(['create', 'myapp', '--mode=client']);

        expect(result, equals(0));
        expect(io.fs.directory('myapp').existsSync(), isTrue);

        // Files that should exist.
        expect(io.fs.file('myapp/pubspec.yaml').existsSync(), isTrue);
        expect(io.fs.file('myapp/lib/main.client.dart').existsSync(), isTrue);
        expect(io.fs.file('myapp/lib/app.dart').existsSync(), isTrue);
        expect(io.fs.file('myapp/web/index.html').existsSync(), isTrue);

        // Files that should not exist.
        expect(io.fs.file('myapp/lib/main.server.dart').existsSync(), isFalse);

        verify(() => io.process.start('/fake/bin/dart', ['pub', 'get'], workingDirectory: '/root/myapp')).called(1);

        final pubspec = io.fs.file('myapp/pubspec.yaml').readAsStringSync();
        expect(pubspec, contains('name: myapp'));
        expect(pubspec, contains('jaspr:\n  mode: client'));
        expect(_sdkConstraintFromPubspec(pubspec), cliSdkConstraint);
      });
    });

    test('creates project with server mode', () async {
      await io.runZoned(() async {
        io.stubDartSDK();
        when(
          () => io.process.start('/fake/bin/dart', ['pub', 'get'], workingDirectory: '/root/myapp'),
        ).thenAnswer((_) async => FakeProcess.sync());

        final result = await runner.run(['create', 'myapp', '--mode=server']);

        expect(result, equals(0));
        expect(io.fs.directory('myapp').existsSync(), isTrue);

        // Files that should exist.
        expect(io.fs.file('myapp/pubspec.yaml').existsSync(), isTrue);
        expect(io.fs.file('myapp/lib/main.client.dart').existsSync(), isTrue);
        expect(io.fs.file('myapp/lib/main.server.dart').existsSync(), isTrue);
        expect(io.fs.file('myapp/lib/app.dart').existsSync(), isTrue);

        // Files that should not exist.
        expect(io.fs.file('myapp/web/index.html').existsSync(), isFalse);

        verify(() => io.process.start('/fake/bin/dart', ['pub', 'get'], workingDirectory: '/root/myapp')).called(1);

        final pubspec = io.fs.file('myapp/pubspec.yaml').readAsStringSync();
        expect(pubspec, contains('name: myapp'));
        expect(pubspec, contains('jaspr:\n  mode: server'));
      });
    });

    test('creates project with static mode', () async {
      await io.runZoned(() async {
        io.stubDartSDK();
        when(
          () => io.process.start('/fake/bin/dart', ['pub', 'get'], workingDirectory: '/root/myapp'),
        ).thenAnswer((_) async => FakeProcess.sync());

        final result = await runner.run(['create', 'myapp', '--mode=static']);

        expect(result, equals(0));
        expect(io.fs.directory('myapp').existsSync(), isTrue);

        // Files that should exist.
        expect(io.fs.file('myapp/pubspec.yaml').existsSync(), isTrue);
        expect(io.fs.file('myapp/lib/main.client.dart').existsSync(), isTrue);
        expect(io.fs.file('myapp/lib/main.server.dart').existsSync(), isTrue);
        expect(io.fs.file('myapp/lib/app.dart').existsSync(), isTrue);

        // Files that should not exist.
        expect(io.fs.file('myapp/web/index.html').existsSync(), isFalse);

        verify(() => io.process.start('/fake/bin/dart', ['pub', 'get'], workingDirectory: '/root/myapp')).called(1);

        final pubspec = io.fs.file('myapp/pubspec.yaml').readAsStringSync();
        expect(pubspec, contains('name: myapp'));
        expect(pubspec, contains('jaspr:\n  mode: static'));
      });
    });

    test('creates project with routing and flutter embedding', () async {
      await io.runZoned(() async {
        io.stubDartSDK();
        when(
          () => io.process.start('/fake/bin/dart', ['pub', 'get'], workingDirectory: '/root/myapp'),
        ).thenAnswer((_) async => FakeProcess.sync());

        final result = await runner.run([
          'create',
          'myapp',
          '--mode=static',
          '--routing=multi-page',
          '--flutter=embedded',
        ]);

        expect(result, equals(0));

        final pubspec = io.fs.file('myapp/pubspec.yaml').readAsStringSync();
        expect(_dependencyFromPubspec(pubspec, 'jaspr_router'), '^${workspaceVersions['jaspr_router']}');
        expect(_dependencyFromPubspec(pubspec, 'jaspr_flutter_embed'), '^${workspaceVersions['jaspr_flutter_embed']}');

        final analysisOptions = io.fs.file('myapp/analysis_options.yaml').readAsStringSync();
        expect(_lintsVersionFromAnalysisOptions(analysisOptions), '^${workspaceVersions['jaspr_lints']}');
      });
    });

    test('creates project from docs template', () async {
      await io.runZoned(() async {
        io.stubDartSDK();
        when(
          () => io.process.start('/fake/bin/dart', ['pub', 'get'], workingDirectory: '/root/myapp'),
        ).thenAnswer((_) async => FakeProcess.sync());

        final result = await runner.run(['create', 'myapp', '--template=docs']);

        expect(result, equals(0));
        expect(io.fs.directory('myapp').existsSync(), isTrue);

        // Files that should exist.
        expect(io.fs.file('myapp/pubspec.yaml').existsSync(), isTrue);
        expect(io.fs.file('myapp/lib/main.client.dart').existsSync(), isTrue);
        expect(io.fs.file('myapp/lib/main.server.dart').existsSync(), isTrue);
        expect(io.fs.file('myapp/content/index.md').existsSync(), isTrue);

        // Files that should not exist.
        expect(io.fs.file('myapp/lib/app.dart').existsSync(), isFalse);
        expect(io.fs.file('myapp/web/index.html').existsSync(), isFalse);

        verify(() => io.process.start('/fake/bin/dart', ['pub', 'get'], workingDirectory: '/root/myapp')).called(1);

        final pubspec = io.fs.file('myapp/pubspec.yaml').readAsStringSync();
        expect(pubspec, contains('name: myapp'));
        expect(pubspec, contains('jaspr:\n  mode: static'));
        expect(_sdkConstraintFromPubspec(pubspec), cliSdkConstraint);
        expect(_dependencyFromPubspec(pubspec, 'jaspr_content'), '^${workspaceVersions['jaspr_content']}');
        expect(_dependencyFromPubspec(pubspec, 'jaspr_router'), '^${workspaceVersions['jaspr_router']}');

        final analysisOptions = io.fs.file('myapp/analysis_options.yaml').readAsStringSync();
        expect(_lintsVersionFromAnalysisOptions(analysisOptions), '^${workspaceVersions['jaspr_lints']}');
      });
    });

    test('installs skills when --skills is passed', () async {
      await io.runZoned(() async {
        io.stubDartSDK();
        when(
          () => io.process.start('/fake/bin/dart', ['pub', 'get'], workingDirectory: '/root/myapp'),
        ).thenAnswer((_) async => FakeProcess.sync());
        when(
          () => io.process.start(
            '/fake/bin/dart',
            ['run', 'skills@', 'get', '-p', 'jaspr', '-a'],
            workingDirectory: '/root/myapp',
            mode: any(named: 'mode'),
          ),
        ).thenAnswer((_) async => FakeProcess.sync());

        final result = await runner.run(['create', 'myapp', '--mode=client', '--skills']);

        expect(result, equals(0));
        verify(
          () => io.process.start(
            '/fake/bin/dart',
            ['run', 'skills@', 'get', '-p', 'jaspr', '-a'],
            workingDirectory: '/root/myapp',
            mode: any(named: 'mode'),
          ),
        ).called(1);
      });
    });

    test('does not install skills when --no-skills is passed', () async {
      await io.runZoned(() async {
        io.stubDartSDK();
        when(
          () => io.process.start('/fake/bin/dart', ['pub', 'get'], workingDirectory: '/root/myapp'),
        ).thenAnswer((_) async => FakeProcess.sync());

        final result = await runner.run(['create', 'myapp', '--mode=client', '--no-skills']);

        expect(result, equals(0));
        verifyNever(
          () => io.process.start(
            '/fake/bin/dart',
            ['run', 'skills@', 'get', '-p', 'jaspr', '-a'],
            workingDirectory: any(named: 'workingDirectory'),
            mode: any(named: 'mode'),
          ),
        );
      });
    });
  });
}

String _sdkConstraintFromPubspec(String pubspec) {
  final yaml = loadYaml(pubspec) as YamlMap;
  return (yaml['environment'] as YamlMap)['sdk'] as String;
}

String _dependencyFromPubspec(String pubspec, String package) {
  final yaml = loadYaml(pubspec) as YamlMap;
  return (yaml['dependencies'] as YamlMap)[package] as String;
}

String _lintsVersionFromAnalysisOptions(String analysisOptions) {
  final yaml = loadYaml(analysisOptions) as YamlMap;
  return ((yaml['plugins'] as YamlMap)['jaspr_lints'] as YamlMap)['version'] as String;
}
