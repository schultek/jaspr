@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:http/http.dart' as http;
import 'package:jaspr/server.dart';
import 'package:jaspr/src/server/server_handler.dart';
import 'package:path/path.dart' as p;
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_proxy/shelf_proxy.dart';
import 'package:test/test.dart';

void main() {
  group('server_handler', () {
    setUpAll(() {
      Jaspr.initializeApp();
    });

    test('drains proxy response when falling through to render handler', () async {
      var streamListened = false;
      var streamDrained = false;

      // Create a mock handler that simulates a proxy returning 404 with a stream body.
      final controller = StreamController<List<int>>(
        onListen: () {
          streamListened = true;
        },
      );
      controller.add([1, 2, 3]);
      unawaited(
        controller.close().then((_) {
          streamDrained = true;
        }),
      );

      Response mockProxyHandler(Request request) {
        return Response.notFound(controller.stream);
      }

      final handler = createHandler(
        (request, render) {
          return Response.ok('rendered page');
        },
        fileHandler: mockProxyHandler,
      );

      final response = await handler(Request('GET', Uri.http('localhost', '/about')));
      expect(response.statusCode, equals(200));
      expect(await response.readAsString(), equals('rendered page'));

      // Wait a tick to allow microtasks to finish.
      await Future.pause(Duration(milliseconds: 50));

      expect(streamListened, isTrue, reason: 'The 404 response body stream must be listened to');
      expect(streamDrained, isTrue, reason: 'The 404 response body stream must be drained');
    });

    test('drains real shelf_proxy response on 404 fallthrough', () async {
      // Upstream server stands in for dev asset server, returning 404 for non-asset requests.
      final upstream = await io.serve((_) => Response.notFound('Not a static file'), InternetAddress.loopbackIPv4, 0);

      final client = http.Client();
      final proxy = proxyHandler('http://localhost:${upstream.port}/', client: client);

      final handler = createHandler(
        (request, render) {
          return Response.ok('rendered page');
        },
        fileHandler: proxy,
        client: client,
      );

      // Make multiple requests through the handler
      for (var i = 0; i < 5; i++) {
        final response = await handler(Request('GET', Uri.http('localhost', '/about')));
        expect(response.statusCode, equals(200));
        expect(await response.readAsString(), equals('rendered page'));
      }

      client.close();
      await upstream.close(force: true);
    });

    test('proxyFileLoader drains non-200 responses', () async {
      var streamListened = false;
      var streamDrained = false;

      final controller = StreamController<List<int>>(
        onListen: () {
          streamListened = true;
        },
      );
      controller.add([1, 2, 3]);
      unawaited(
        controller.close().then((_) {
          streamDrained = true;
        }),
      );

      Response mockProxyHandler(Request request) {
        return Response.notFound(controller.stream);
      }

      final loader = proxyFileLoader(Request('GET', Uri.http('localhost', '/about')), mockProxyHandler);
      final result = await loader('index.html');

      expect(result, isNull);

      await Future.pause(Duration(milliseconds: 50));
      expect(streamListened, isTrue, reason: 'proxyFileLoader must listen to 404 body stream');
      expect(streamDrained, isTrue, reason: 'proxyFileLoader must drain 404 body stream');
    });

    test('routes reaching render handler vs blocked DWDS/internal endpoints', () async {
      final handler = createHandler(
        (request, render) {
          return Response.ok('rendered: ${request.url.path}');
        },
        fileHandler: (_) => Response.notFound(''),
      );

      // Valid debug routes containing 'dwds' reach render handler
      var response = await handler(Request('GET', Uri.http('localhost', '/guides/dwds')));
      expect(response.statusCode, equals(200));
      expect(await response.readAsString(), equals('rendered: guides/dwds'));

      response = await handler(Request('GET', Uri.http('localhost', '/dwds')));
      expect(response.statusCode, equals(200));
      expect(await response.readAsString(), equals('rendered: dwds'));

      // Valid route '/null' reaches render handler
      response = await handler(Request('GET', Uri.http('localhost', '/null')));
      expect(response.statusCode, equals(200));
      expect(await response.readAsString(), equals('rendered: null'));

      // DWDS concrete endpoint prefixes return 404
      response = await handler(Request('GET', Uri.http('localhost', r'/$dwdsSseHandler')));
      expect(response.statusCode, equals(404));

      response = await handler(Request('GET', Uri.http('localhost', r'/$dwdsExtensionAuthentication')));
      expect(response.statusCode, equals(404));

      // Jaspr internal endpoint prefixes return 404
      response = await handler(Request('GET', Uri.http('localhost', r'/$jasprMessageHandler')));
      expect(response.statusCode, equals(404));
    });
  });

  group('compiledExecutableDir', () {
    final bundle = p.join('app', 'bundle');

    test('returns the directory of an executable with an appended snapshot', () {
      final executable = p.join(bundle, 'bin', 'main');
      expect(compiledExecutableDir(executable, executable), equals(p.join(bundle, 'bin')));
    });

    test('returns the executable directory for a Linux bundle snapshot', () {
      expect(
        compiledExecutableDir(p.join(bundle, 'lib', 'libdartaotmain.so'), p.join(bundle, 'bin', 'main')),
        equals(p.join(bundle, 'bin')),
      );
    });

    test('returns the executable directory for another entry point of a Linux bundle', () {
      expect(
        compiledExecutableDir(p.join(bundle, 'lib', 'libdartaotworker.so'), p.join(bundle, 'bin', 'main')),
        equals(p.join(bundle, 'bin')),
      );
    });

    test('returns null for a snapshot from another bundle', () {
      expect(
        compiledExecutableDir(p.join('other', 'lib', 'libdartaotmain.so'), p.join(bundle, 'bin', 'main')),
        isNull,
      );
    });

    test('returns null when running from source', () {
      expect(compiledExecutableDir(p.join('app', 'bin', 'main.dart'), p.join('sdk', 'bin', 'dart')), isNull);
    });

    test('returns null for an AOT snapshot run by dartaotruntime', () {
      expect(compiledExecutableDir(p.join('app', 'main.aot'), p.join('sdk', 'bin', 'dartaotruntime')), isNull);
    });
  });

  group('findRootProjectDir', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('jaspr_project_dir');
    });

    tearDown(() {
      tempDir.deleteSync(recursive: true);
    });

    Uri scriptIn(String dir) => Uri.file(p.join(dir, 'page.dill'));
    final dart = p.join('sdk', 'bin', 'dart');

    test('returns the closest directory with a pubspec.yaml above the script', () {
      File(p.join(tempDir.path, 'pubspec.yaml')).writeAsStringSync('name: app');
      final binDir = Directory(p.join(tempDir.path, 'bin'))..createSync();

      expect(
        findRootProjectDir(script: scriptIn(binDir.path), resolvedExecutable: dart, workingDir: binDir.path),
        equals(tempDir.path),
      );
    });

    test('falls back to the working directory', () {
      final scriptDir = Directory(p.join(tempDir.path, 'snapshot'))..createSync();
      final projectDir = Directory(p.join(tempDir.path, 'project'))..createSync();
      File(p.join(projectDir.path, 'pubspec.yaml')).writeAsStringSync('name: app');

      expect(
        findRootProjectDir(script: scriptIn(scriptDir.path), resolvedExecutable: dart, workingDir: projectDir.path),
        equals(projectDir.path),
      );
    });

    test('returns null instead of throwing when there is no pubspec.yaml', () {
      expect(
        findRootProjectDir(script: scriptIn(tempDir.path), resolvedExecutable: dart, workingDir: tempDir.path),
        isNull,
      );
    });
  });

  // Runs in a new process, because the top-level `webDir` is only computed once.
  test('renderComponent works without a project directory', () async {
    final tempDir = Directory.systemTemp.createTempSync('jaspr_outside_package');
    addTearDown(() => tempDir.deleteSync(recursive: true));
    final script = File(
      'test/server/outside_package/render_documents.dart',
    ).copySync(p.join(tempDir.path, 'render_documents.dart'));
    final packageConfig = await Isolate.packageConfig;

    final result = await Process.run(
      Platform.resolvedExecutable,
      ['--packages=${packageConfig!.toFilePath()}', script.path],
      workingDirectory: tempDir.path,
    );
    expect(result.exitCode, equals(0), reason: '${result.stderr}');

    final output = jsonDecode(result.stdout as String) as Map<String, Object?>;
    expect(output['document'], contains('<body><p>Hello</p></body>'));
    expect(
      output['templateError'],
      equals('TemplateNotFoundError: The template "index.template.html" was not found.'),
    );
  });
}
