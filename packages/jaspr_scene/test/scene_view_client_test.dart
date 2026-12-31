@TestOn('browser')
library;

import 'package:jaspr/dom.dart';
import 'package:jaspr_scene/jaspr_scene.dart';
import 'package:jaspr_scene/scene.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:universal_web/web.dart' as web;

// The test server has no assets for the engine, so it always fails to load here.
void main() {
  testClient('shows the error and tries again', (tester) async {
    final errors = <Object>[];
    late void Function() retry;
    tester.pumpComponent(
      SceneView(
        loadingBuilder: (_, progress) => p([.text('Loading ${(progress * 100).round()}%')]),
        errorBuilder: (context, error, onRetry) {
          errors.add(error);
          retry = onRetry;
          return const p([.text('Failed')]);
        },
        builder: (context) => throw StateError('The scene must not build without the engine.'),
      ),
    );
    expect(find.text('Loading 0%'), findsOneComponent);

    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(finder, findsOneComponent);
    }

    await waitFor(find.text('Failed'));
    expect(find.text('Loading 0%'), findsNothing);
    expect(errors, isNotEmpty);
    expect(SceneEngine.isReady, isFalse);

    // Count the requests, since a repeated error could also be the one from before.
    int requests() => web.window.performance.getEntriesByType('resource').length;
    final before = requests();
    errors.clear();
    retry();
    await pumpEventQueue(times: 1);
    await waitFor(find.text('Failed'));
    expect(errors, isNotEmpty);
    expect(requests(), greaterThan(before));
  });

  testClient('can be removed while the engine loads', (tester) async {
    tester.pumpComponent(SceneView(errorBuilder: (_, _, _) => const p([.text('Failed')])));
    tester.binding.detachRootComponent();
    await Future<void>.delayed(const Duration(milliseconds: 200));
  });

  test('the asset base cannot change after the engine started', () async {
    SceneEngine.assetBase = '/assets/3d';
    expect(SceneEngine.assetBase, '/assets/3d/');
    final load = SceneEngine.ensureInitialized();
    expect(() => SceneEngine.assetBase = '/other', throwsStateError);
    await expectLater(load, throwsA(anything));
  });
}
