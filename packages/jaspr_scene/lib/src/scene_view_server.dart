import 'package:jaspr/dom.dart' show Styles;
import 'package:jaspr/jaspr.dart';

import 'scene_render_mode.dart';
import 'scene_view_element.dart';

// The server never calls these functions. Their parameters are dynamic,
// so that an app can use the types of the engine without importing it.

typedef SceneCameraBuilder = dynamic Function(Duration elapsed);
typedef SceneTickCallback = void Function(Duration elapsed, double deltaSeconds);
typedef SceneErrorBuilder = Component Function(BuildContext context, Object error, VoidCallback retry);
typedef ScenePointerCallback = void Function(ScenePointerEvent event);
typedef ScenePointerEvent = dynamic;

class SceneViewController {
  bool get isAttached => false;
  dynamic get scene => null;
  dynamic get camera => null;
  void requestFrame() {}
}

/// The server's version of a view, which only renders the canvas and the fallback.
///
/// It doesn't import the engine, which would otherwise be compiled each time the server starts.
/// Its constructor has to match the one of the client.
class SceneView extends StatelessComponent {
  const SceneView({
    this.builder,
    this.onCreated,
    this.cameraBuilder,
    this.controller,
    this.environmentIntensity = 1.0,
    this.exposure = 1.0,
    this.renderMode = SceneRenderMode.continuous,
    this.pixelRatio,
    this.onTick,
    this.onClick,
    this.onPointerMove,
    this.fallback,
    this.errorBuilder,
    this.label,
    this.id,
    this.classes,
    this.styles,
    this.attributes,
    super.key,
  });

  final List<Component> Function(BuildContext context)? builder;
  final void Function(dynamic scene)? onCreated;
  final SceneCameraBuilder? cameraBuilder;
  final SceneViewController? controller;
  final double environmentIntensity;
  final double exposure;
  final SceneRenderMode renderMode;
  final double? pixelRatio;
  final SceneTickCallback? onTick;
  final ScenePointerCallback? onClick;
  final ScenePointerCallback? onPointerMove;
  final Component? fallback;
  final SceneErrorBuilder? errorBuilder;
  final String? label;
  final String? id;
  final String? classes;
  final Styles? styles;
  final Map<String, String>? attributes;

  @override
  Component build(BuildContext context) {
    return SceneViewElement(
      label: label,
      id: id,
      classes: classes,
      styles: styles,
      attributes: attributes,
      children: [?fallback],
    );
  }
}
