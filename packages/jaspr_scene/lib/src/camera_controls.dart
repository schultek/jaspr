import 'package:jaspr/jaspr.dart';
import 'package:scene3d/scene.dart' show CameraComponent, Node;

import 'camera_controllers.dart';
import 'scene_nodes.dart';
import 'scene_view.dart';

/// Moves the camera with the mouse, touch and keyboard.
///
/// Place it anywhere in the scene. It adds a camera, unless [controller] is already attached to a node.
class CameraControls extends StatefulComponent {
  /// Creates controls that use [controller].
  ///
  /// Keep the controller between builds, since a new one starts from its initial position.
  const CameraControls({required this.controller, this.enabled = true, super.key});

  /// Turns the input of the view into the movement of the camera.
  final CameraController controller;

  /// Whether the user can move the camera.
  final bool enabled;

  @override
  State<CameraControls> createState() => _CameraControlsState();
}

class _CameraControlsState extends State<CameraControls> {
  SceneViewState? _view;
  Node? _node;

  void _attach() {
    final controller = component.controller;
    if (!controller.isAttached) {
      _node = Node(name: 'CameraControls')
        ..addComponent(CameraComponent())
        ..addComponent(controller);
    }
    if (component.enabled) _view?.setControls(controller);
  }

  void _detach(CameraController controller) {
    _view?.removeControls(controller);
    _node?.removeComponent(controller);
    _node = null;
  }

  @override
  void initState() {
    super.initState();
    _view = SceneScope.maybeOf(context)?.view;
    _attach();
  }

  @override
  void didUpdateComponent(CameraControls oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!identical(component.controller, oldComponent.controller)) {
      _detach(oldComponent.controller);
      _attach();
    } else if (component.enabled != oldComponent.enabled) {
      if (component.enabled) {
        _view?.setControls(component.controller);
      } else {
        _view?.removeControls(component.controller);
      }
    }
  }

  @override
  void dispose() {
    _detach(component.controller);
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    return switch (_node) {
      final node? => SceneNodeHost(node: node),
      null => const Component.empty(),
    };
  }
}
