@TestOn('vm')
library;

import 'dart:io';
import 'dart:isolate';

import 'package:jaspr/dom.dart';
import 'package:jaspr_scene/jaspr_scene.dart';
import 'package:jaspr_test/server_test.dart';

void main() {
  testServer('renders the canvas and the loading state without building the scene', (tester) async {
    tester.pumpComponent(
      SceneView(
        id: 'view',
        classes: 'scene',
        label: 'A cube',
        loadingBuilder: (_, progress) => p([.text('Loading ${(progress * 100).round()}%')]),
        builder: (context) => throw StateError('The server must not build the scene.'),
        // The parameters are dynamic on the server, since it doesn't know the types of the engine.
        onCreated: (scene) => scene.root.visible = true,
        onClick: (event) => event.node,
      ),
    );

    final response = await tester.request('/');
    expect(response.statusCode, 200);
    final view = response.document!.querySelector('#view')!;
    expect(view.classes, contains('scene'));
    final canvas = view.children.first;
    expect(canvas.localName, 'canvas');
    expect(canvas.attributes, containsPair('aria-label', 'A cube'));
    expect(view.querySelector('p')!.text, 'Loading 0%');
  });

  test('the server does not import the engine', () async {
    // Compile a program to see everything it imports, including through conditional imports.
    final directory = Directory.systemTemp.createTempSync('jaspr_scene_test');
    addTearDown(() => directory.deleteSync(recursive: true));
    final depfile = File('${directory.path}/deps');
    final package = (await Isolate.resolvePackageUri(Uri.parse('package:jaspr_scene/jaspr_scene.dart')))!;
    final config = (await Isolate.packageConfig)!;
    final result = await Process.run(Platform.resolvedExecutable, [
      'compile',
      'kernel',
      '--packages=${config.toFilePath()}',
      '--depfile=${depfile.path}',
      '--output=${directory.path}/out.dill',
      File.fromUri(package.resolve('../test/fixtures/server_app.dart')).path,
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final dependencies = depfile.readAsStringSync();
    expect(dependencies, contains('scene_view_server.dart'));
    expect(dependencies, isNot(contains('scene3d')));
    expect(dependencies, isNot(contains('scene_core')));
  });
}
