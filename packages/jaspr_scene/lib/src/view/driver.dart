import 'package:scene3d/scene.dart';

/// Draws a scene to a canvas element.
abstract interface class SceneCanvas {
  /// How many frames have reached the canvas so far.
  int get framesShown;

  void present(Scene scene, Camera camera, {double? pixelRatio});
}
