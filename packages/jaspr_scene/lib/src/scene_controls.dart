import 'dart:math' as math;

import 'package:jaspr/jaspr.dart';
import 'package:scene3d/scene.dart' show CameraComponent, Node;
import 'package:vector_math/vector_math.dart' show Vector3;

import 'camera_controllers.dart';
import 'scene_nodes.dart';
import 'scene_view.dart';

/// Moves the camera with the mouse, touch and keyboard.
///
/// It adds a camera to the scene, unless [controller] is already attached to a node.
/// Use [OrbitControls] if you don't need the controller yourself.
class SceneControls extends StatefulComponent {
  /// Creates controls that use [controller].
  ///
  /// Keep the controller between builds, since a new one starts from its initial position.
  const SceneControls(this.controller, {super.key});

  /// Turns the input of the view into the movement of the camera.
  final CameraController controller;

  @override
  State<SceneControls> createState() => _SceneControlsState();
}

class _SceneControlsState extends State<SceneControls> {
  SceneViewState? _view;
  Node? _node;

  void _attach() {
    final controller = component.controller;
    if (!controller.isAttached) {
      _node = Node(name: 'SceneControls')
        ..addComponent(CameraComponent())
        ..addComponent(controller);
    }
    _view?.setControls(controller);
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
  void didUpdateComponent(SceneControls oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!identical(component.controller, oldComponent.controller)) {
      _detach(oldComponent.controller);
      _attach();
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

/// Lets the user orbit around a point by dragging, zoom by scrolling, and pan with two fingers.
///
/// The properties only set the initial position and limits. Changing them later has no effect,
/// so use [SceneControls] with an [OrbitCameraController] to move the camera from code.
class OrbitControls extends StatefulComponent {
  /// Creates controls that orbit around [target].
  const OrbitControls({
    this.target,
    this.distance = 6,
    this.azimuth = 0,
    this.polar = 0.3,
    this.minDistance = 0.1,
    this.maxDistance = double.infinity,
    this.minPolar = -math.pi / 2 + 0.02,
    this.maxPolar = math.pi / 2 - 0.02,
    this.smoothing = 0.12,
    super.key,
  });

  /// The point in the center. Defaults to the origin.
  final Vector3? target;

  /// The distance of the camera from [target].
  final double distance;

  /// The angle around the vertical axis, in radians. At 0, the camera looks at the front of a model.
  final double azimuth;

  /// The angle above the horizon, in radians.
  final double polar;

  /// The closest distance to zoom to.
  final double minDistance;

  /// The farthest distance to zoom to.
  final double maxDistance;

  /// The lowest [polar] angle.
  final double minPolar;

  /// The highest [polar] angle.
  final double maxPolar;

  /// About how many seconds the camera takes to come to rest.
  final double smoothing;

  @override
  State<OrbitControls> createState() => _OrbitControlsState();
}

class _OrbitControlsState extends State<OrbitControls> {
  late final _controller = OrbitCameraController(
    target: component.target,
    distance: component.distance,
    azimuth: component.azimuth,
    polar: component.polar,
    minDistance: component.minDistance,
    maxDistance: component.maxDistance,
    minPolar: component.minPolar,
    maxPolar: component.maxPolar,
    smoothing: component.smoothing,
  );

  @override
  Component build(BuildContext context) => SceneControls(_controller);
}
