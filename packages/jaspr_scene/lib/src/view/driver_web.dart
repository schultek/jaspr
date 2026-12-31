import 'dart:js_interop';

import 'package:scene3d/scene.dart';
import 'package:scene_core/browser.dart';
import 'package:scene_core/gpu.dart' as gpu;
import 'package:universal_web/web.dart' as web;

import 'driver.dart';

SceneCanvas createSceneCanvas(web.HTMLCanvasElement canvas) => _WebSceneCanvas(canvas);

class _WebSceneCanvas implements SceneCanvas {
  _WebSceneCanvas(web.HTMLCanvasElement canvas) : _presenter = _CountingPresenter(CanvasPresenter(canvas));

  final _CountingPresenter _presenter;

  @override
  int get framesShown => _presenter.framesShown;

  @override
  void present(Scene scene, Camera camera, {double? pixelRatio}) {
    scene.presentView(camera, _presenter, pixelRatio: pixelRatio);
  }
}

/// Counts the frames that reach the canvas,
/// since a scene that waits for its shaders doesn't present anything.
class _CountingPresenter implements ViewPresenter {
  _CountingPresenter(this._delegate);

  final CanvasPresenter _delegate;
  int framesShown = 0;

  @override
  Rect2D get bounds => _delegate.bounds;

  @override
  void present(gpu.Texture texture, int viewIndex, Rect2D source, Rect2D destination, SamplingQuality quality) {
    _delegate.present(texture, viewIndex, source, destination, quality);
    framesShown++;
  }
}

void Function() observeVisibility(web.Element element, void Function(bool visible) onChange) {
  final observer = web.IntersectionObserver(
    (JSArray<web.IntersectionObserverEntry> entries, web.IntersectionObserver _) {
      final all = entries.toDart;
      if (all.isNotEmpty) onChange(all.last.isIntersecting);
    }.toJS,
    web.IntersectionObserverInit(rootMargin: '100px'),
  );
  observer.observe(element);
  return () => observer.disconnect();
}

/// Returns whether the user prefers reduced motion, and a function to stop listening to changes.
(bool, void Function()) observeReducedMotion(void Function(bool value) onChange) {
  final query = web.window.matchMedia('(prefers-reduced-motion: reduce)');
  final listener = ((web.Event _) => onChange(query.matches)).toJS;
  query.addEventListener('change', listener);
  return (query.matches, () => query.removeEventListener('change', listener));
}
