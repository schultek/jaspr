// Ported from flutter_scene (https://github.com/bdero/flutter_scene).
// Copyright (c) 2023 Brandon DeRosier. See THIRD_PARTY_NOTICES.md for the license.

import 'dart:math' as math;

import 'package:meta/meta.dart';
import 'package:scene3d/scene.dart' show CameraComponent, Node, OrthographicProjection, Size2D;
import 'package:vector_math/vector_math.dart';

import 'scene_component.dart';

/// Drives a camera node's transform from continuous input.
///
/// A camera controller is a [SceneComponent] you attach to the node that carries a
/// [CameraComponent]. It owns the camera's state (where it is, what it looks
/// at) and eases toward that state every frame, writing the owning node's
/// transform through [Node.lookAtFrom]. Input arrives as device-agnostic
/// intent (drag, scroll, keys) which the concrete controllers map to their own
/// motion; a `SceneView` forwards the input on its canvas here, and
/// application code can call the same hooks (or the higher-level intent methods
/// on each subclass) directly.
///
/// Smoothing is frame-rate independent: [smoothing] is the approximate time in
/// seconds the camera takes to settle after input stops, so the feel is the
/// same at any frame rate. Concrete controllers: [OrbitCameraController],
/// [FlyCameraController], [FollowCameraController].
abstract class CameraController extends SceneComponent {
  /// Creates a controller with the given [smoothing] settle time in seconds.
  CameraController({this.smoothing = 0.12});

  /// Approximate time in seconds to settle after input stops (reach ~1% of the
  /// remaining offset). Zero moves instantly with no easing.
  double smoothing;

  /// The size of the view driving this controller, in logical pixels.
  ///
  /// Set by the `SceneView` so pixel-space input can be normalized to the
  /// view. Defaults to a unit size so a controller driven only through its
  /// intent methods still behaves.
  Size2D viewportSize = const Size2D(1.0, 1.0);

  static const double _kLog100 = 4.605170185988091; // -ln(0.01)
  static const double _maxFrameSeconds = 0.1;

  /// Whether the camera is still easing toward its goal,
  /// so that a view that draws on demand has to draw another frame.
  bool get isMoving => false;

  /// The fraction of the remaining offset to consume this frame for a
  /// frame-rate independent exponential settle. One when [smoothing] is zero.
  @protected
  double smoothingResponse(double deltaSeconds) => settleResponse(smoothing, deltaSeconds);

  /// [smoothingResponse] for an explicit [smoothingSeconds], so a controller
  /// can settle different quantities (look versus movement) at different rates.
  @protected
  double settleResponse(double smoothingSeconds, double deltaSeconds) {
    if (smoothingSeconds <= 0.0) return 1.0;
    return 1 - math.exp(-deltaSeconds * _kLog100 / smoothingSeconds);
  }

  /// Clamps a frame delta so a stall or a paused view does not teleport the
  /// camera when it resumes.
  @protected
  double clampDeltaSeconds(double deltaSeconds) => deltaSeconds.clamp(0.0, _maxFrameSeconds);

  /// A primary drag (one finger, or a left-button mouse drag), in logical
  /// pixels. The default rotates/looks; override to remap.
  void handleDragUpdate(Vector2 delta) {}

  /// A secondary drag (right-button mouse drag), in logical pixels. The
  /// default pans where the controller supports it.
  void handleSecondaryDragUpdate(Vector2 delta) {}

  /// A two-plus finger gesture: [scaleFactor] is the incremental pinch factor
  /// since the last update (>1 spreading, <1 pinching) and [focalDelta] is the
  /// centroid movement in logical pixels.
  void handleScaleUpdate(double scaleFactor, Vector2 focalDelta) {}

  /// A scroll/wheel notch; [scrollDelta] follows the platform sign (positive
  /// scrolling down/away).
  void handleScroll(double scrollDelta) {}

  /// A keyboard event for the physical key [code], such as `KeyW`;
  /// controllers that move on keys track held state here.
  /// Returns true when the key is consumed (so the driver can stop it
  /// propagating and the platform does not beep at a held movement key).
  bool handleKeyEvent(String code, {required bool isDown}) => false;

  /// Releases any held input (call when the driving view loses focus so keys
  /// released elsewhere do not stick).
  void releaseInput() {}
}

/// Orbits the camera around a fixed [target] point: drag rotates, scroll or
/// pinch dollies in and out, and a two-finger or secondary drag pans the
/// target across the view.
///
/// The camera rides a turntable, an [azimuth] around world up and a [polar]
/// elevation clamped just short of straight up/down, so the horizon stays
/// level and the view never flips over the poles. Distance-scaled dolly keeps
/// the zoom feeling constant whether the camera is close or far.
///
/// With an [OrthographicProjection], where moving the eye does not change the
/// image size, dolly scales the projection's [OrthographicProjection.zoom]
/// by the same ratio instead, so zoom set in code or an inspector is kept and
/// scaled from. The eye holds the distance it had when the controller started
/// driving that projection, so the clip planes stay where they were
/// authored.
///
/// Attach it to a node that also carries a [CameraComponent]. Drive it with
/// a `CameraControls`, or call [orbitBy] / [dollyBy] / [panBy] directly.
class OrbitCameraController extends CameraController {
  /// Creates an orbit controller framing [target] from [distance] at the given
  /// [azimuth] and [polar] angles (radians).
  ///
  /// [azimuth] 0 puts the eye on the target's `+Z` side, facing the front of a
  /// glTF model, and grows by the right-hand rule about `+Y` (toward `+X`
  /// first), so `pi` looks at the model from behind. [polar] 0 is level with
  /// the target; positive raises the eye.
  OrbitCameraController({
    Vector3? target,
    double distance = 6.0,
    double azimuth = 0.0,
    double polar = 0.3,
    this.minDistance = 0.1,
    this.maxDistance = double.infinity,
    this.minPolar = -_polarLimit,
    this.maxPolar = _polarLimit,
    this.rotateSpeed = math.pi,
    this.dollySpeed = 0.15,
    this.panSpeed = 1.0,
    this.scrollSensitivity = 1 / 120,
    super.smoothing,
  }) : _target = (target ?? Vector3.zero()).clone(),
       _targetGoal = (target ?? Vector3.zero()).clone(),
       _distance = distance,
       _distanceGoal = distance,
       _azimuth = azimuth,
       _azimuthGoal = azimuth,
       _polar = polar.clamp(minPolar, maxPolar),
       _polarGoal = polar.clamp(minPolar, maxPolar);

  static const double _polarLimit = math.pi / 2 - 0.02;

  /// Closest and farthest the camera may dolly. [minDistance] must be > 0.
  double minDistance;
  double maxDistance;

  /// Elevation clamp (radians), kept just inside +-pi/2 so the view never
  /// flips over the poles.
  double minPolar;
  double maxPolar;

  /// Radians of orbit per view-height of drag.
  double rotateSpeed;

  /// Proportional dolly rate; the distance changes by `exp(-amount*dollySpeed)`
  /// so a step feels the same near or far.
  double dollySpeed;

  /// Pan distance as a multiple of the drag fraction times the orbit distance.
  double panSpeed;

  /// Dolly steps per unit of scroll delta.
  double scrollSensitivity;

  Vector3 _target;
  Vector3 _targetGoal;
  double _distance;
  double _distanceGoal;
  // The orthographic projection this controller drives, the eye distance it
  // holds for it, and the distance its zoom was last scaled at. Null for
  // perspective; replaced when a new projection is assigned.
  ({OrthographicProjection projection, double eyeDistance, double zoomedAt})? _orthographic;

  double _azimuth;
  double _azimuthGoal;
  double _polar;
  double _polarGoal;

  /// The point the camera orbits (its eased, current value).
  Vector3 get target => _target.clone();
  set target(Vector3 value) {
    _target = value.clone();
    _targetGoal = value.clone();
  }

  /// Distance from [target] to the camera.
  double get distance => _distance;

  /// Rotates the orbit by [deltaAzimuth] (around world up) and [deltaPolar]
  /// (elevation), radians. Polar is clamped to [[minPolar], [maxPolar]].
  void orbitBy(double deltaAzimuth, double deltaPolar) {
    _azimuthGoal += deltaAzimuth;
    _polarGoal = (_polarGoal + deltaPolar).clamp(minPolar, maxPolar);
  }

  /// Dollies toward ([amount] > 0) or away from ([amount] < 0) the target,
  /// proportional to the current distance and clamped to the distance limits.
  void dollyBy(double amount) {
    _distanceGoal = (_distanceGoal * math.exp(-amount * dollySpeed)).clamp(
      minDistance,
      maxDistance,
    );
  }

  /// Pans the target across the view by [fraction] of the viewport (its
  /// components in `[-1, 1]`), scaled by distance so the world tracks the drag.
  void panBy(Vector2 fraction) {
    final forward = (_targetGoal - _eyeFor(_targetGoal, _distance)).normalized();
    final right = forward.cross(Vector3(0.0, 1.0, 0.0))..normalize();
    final up = right.cross(forward)..normalize();
    final shift = (right * -fraction.x + up * fraction.y) * (_distance * panSpeed);
    _targetGoal += shift;
  }

  /// Frames [bounds] by centering the target and dollying to fit its bounding
  /// sphere, with [margin] padding.
  void frame(Aabb3 bounds, {double margin = 1.5}) {
    _targetGoal = bounds.center;
    final radius = math.max((bounds.max - bounds.min).length * 0.5, 1e-4);
    _distanceGoal = (radius * 2 * margin).clamp(minDistance, maxDistance);
  }

  @override
  void handleDragUpdate(Vector2 delta) {
    final k = rotateSpeed / viewportSize.height;
    orbitBy(-delta.x * k, -delta.y * k);
  }

  @override
  void handleSecondaryDragUpdate(Vector2 delta) {
    panBy(
      Vector2(delta.x / viewportSize.height, delta.y / viewportSize.height),
    );
  }

  @override
  void handleScaleUpdate(double scaleFactor, Vector2 focalDelta) {
    if (scaleFactor != 1.0) dollyBy(scaleFactor - 1.0);
    if (focalDelta != Vector2.zero()) {
      panBy(
        Vector2(
          focalDelta.x / viewportSize.height,
          focalDelta.y / viewportSize.height,
        ),
      );
    }
  }

  @override
  void handleScroll(double scrollDelta) => dollyBy(-scrollDelta * scrollSensitivity);

  @override
  bool get isMoving =>
      (_azimuthGoal - _azimuth).abs() > 1e-4 ||
      (_polarGoal - _polar).abs() > 1e-4 ||
      (_distanceGoal - _distance).abs() > _distance * 1e-4 ||
      _targetGoal.distanceTo(_target) > _distance * 1e-4;

  @override
  void update(double deltaSeconds) {
    final r = smoothingResponse(clampDeltaSeconds(deltaSeconds));
    _azimuth += (_azimuthGoal - _azimuth) * r;
    _polar += (_polarGoal - _polar) * r;
    _distance += (_distanceGoal - _distance) * r;
    _target += (_targetGoal - _target) * r;
    var eyeDistance = _distance;
    final projection = node.getComponent<CameraComponent>()?.projection;
    if (projection is OrthographicProjection) {
      var state = _orthographic;
      if (state == null || !identical(state.projection, projection)) {
        state = (
          projection: projection,
          eyeDistance: _distance,
          zoomedAt: _distance,
        );
      } else if (_distance != state.zoomedAt) {
        // Scale by this frame's dolly only, so zoom set elsewhere survives.
        projection.zoom *= state.zoomedAt / _distance;
        state = (
          projection: projection,
          eyeDistance: state.eyeDistance,
          zoomedAt: _distance,
        );
      }
      _orthographic = state;
      eyeDistance = state.eyeDistance;
    } else {
      _orthographic = null;
    }
    node.lookAtFrom(_eyeFor(_target, eyeDistance), _target);
  }

  // The camera eye for a given pivot, from the current azimuth/polar and
  // [distance].
  Vector3 _eyeFor(Vector3 pivot, double distance) {
    final horizontal = math.cos(_polar) * distance;
    return pivot +
        Vector3(math.sin(_azimuth), 0.0, math.cos(_azimuth)) * horizontal +
        Vector3(0.0, math.sin(_polar) * distance, 0.0);
  }
}

/// A free-look flying camera: drag to look, WASD to move on the look plane
/// (strafing ignores pitch so looking down does not drift into the floor),
/// Q/E to move down/up, and shift to boost speed.
///
/// Yaw and a pitch clamped short of vertical drive the view, with roll pinned
/// level, so it never rolls or flips over the poles. Set [moveVertical] false
/// for a grounded first-person camera: Q/E are ignored and forward/back stays
/// horizontal.
///
/// Attach it to a node that also carries a [CameraComponent]. Drive it with
/// a `CameraControls`, or call [look] and set the move keys directly.
class FlyCameraController extends CameraController {
  /// Creates a fly controller starting at [position] with the given [yaw] and
  /// [pitch] (radians).
  FlyCameraController({
    Vector3? position,
    double yaw = 0.0,
    double pitch = 0.0,
    this.speed = 5.0,
    this.boostMultiplier = 4.0,
    this.lookSensitivity = 0.005,
    this.movementSmoothing = 0.0,
    this.moveVertical = true,
    this.pitchLimit = _defaultPitchLimit,
    super.smoothing = 0.0,
  }) : _position = (position ?? Vector3(0.0, 2.0, 5.0)).clone(),
       _yaw = yaw,
       _yawGoal = yaw,
       _pitch = pitch.clamp(-_defaultPitchLimit, _defaultPitchLimit),
       _pitchGoal = pitch.clamp(-_defaultPitchLimit, _defaultPitchLimit);

  static const double _defaultPitchLimit = 1.5; // ~86 degrees

  /// The movement keys this controller consumes.
  static final Set<String> moveKeys = {
    'KeyW',
    'KeyA',
    'KeyS',
    'KeyD',
    'KeyQ',
    'KeyE',
    'ShiftLeft',
    'ShiftRight',
  };

  /// Movement speed, world units per second.
  double speed;

  /// Speed multiplier while shift is held.
  double boostMultiplier;

  /// Radians of look per logical pixel of drag.
  double lookSensitivity;

  /// Settle time in seconds for the velocity easing (0 moves instantly).
  double movementSmoothing;

  /// Whether Q/E move vertically and forward/back follows pitch. When false the
  /// camera is grounded (first-person): Q/E ignored, forward/back stays level.
  bool moveVertical;

  /// Maximum pitch magnitude (radians), kept short of vertical.
  double pitchLimit;

  Vector3 _position;
  double _yaw;
  double _yawGoal;
  double _pitch;
  double _pitchGoal;
  final Set<String> _heldKeys = {};
  final Vector3 _velocity = Vector3.zero();

  // Held until changed, and summed with the held keys so either can drive the
  // camera without cancelling the other.
  final Vector2 _moveInput = Vector2.zero();
  double _elevateInput = 0.0;
  bool _boostInput = false;

  /// World-space eye position.
  Vector3 get position => _position.clone();
  set position(Vector3 value) => _position = value.clone();

  /// The unit look direction. At yaw 0, pitch 0 this is `(0, 0, -1)`.
  Vector3 get forward {
    final cp = math.cos(_pitch);
    return Vector3(
      -math.sin(_yaw) * cp,
      math.sin(_pitch),
      -math.cos(_yaw) * cp,
    );
  }

  /// Unit horizontal direction to the camera's right.
  Vector3 get right => Vector3(math.cos(_yaw), 0.0, -math.sin(_yaw));

  /// Sets movement intent from an input system, a gamepad, or touch controls.
  ///
  /// [move] is `-1..1` per axis with +X right and +Y forward, matching
  /// `ThirdPersonControllerComponent.setMoveInput`. [elevate] is `-1..1` with
  /// +1 up and is ignored when [moveVertical] is false. [boost] applies
  /// [boostMultiplier].
  ///
  /// The intent holds until changed and adds to the built-in key handling.
  /// A partial push moves at partial speed; the combined direction is only
  /// shortened when it exceeds unit length.
  void setMoveInput(Vector2 move, {double elevate = 0.0, bool boost = false}) {
    _moveInput.setFrom(move);
    _elevateInput = elevate;
    _boostInput = boost;
  }

  /// Rotates the view by a drag delta (logical pixels). Horizontal drags turn,
  /// vertical drags pitch (clamped short of vertical).
  void look(Vector2 delta) {
    _yawGoal -= delta.x * lookSensitivity;
    _pitchGoal = (_pitchGoal - delta.y * lookSensitivity).clamp(
      -pitchLimit,
      pitchLimit,
    );
  }

  @override
  void handleDragUpdate(Vector2 delta) => look(delta);

  @override
  bool handleKeyEvent(String code, {required bool isDown}) {
    if (!moveKeys.contains(code)) return false;
    if (isDown) {
      _heldKeys.add(code);
    } else {
      _heldKeys.remove(code);
    }
    return true;
  }

  @override
  void releaseInput() {
    _heldKeys.clear();
    _moveInput.setZero();
    _elevateInput = 0.0;
    _boostInput = false;
    _velocity.setZero();
  }

  @override
  bool get isMoving =>
      _heldKeys.isNotEmpty ||
      _moveInput.length2 > 0 ||
      _elevateInput != 0 ||
      _velocity.length2 > 1e-8 ||
      (_yawGoal - _yaw).abs() > 1e-4 ||
      (_pitchGoal - _pitch).abs() > 1e-4;

  @override
  void update(double deltaSeconds) {
    final dt = clampDeltaSeconds(deltaSeconds);
    final lookR = smoothingResponse(dt);
    _yaw += (_yawGoal - _yaw) * lookR;
    _pitch += (_pitchGoal - _pitch) * lookR;

    final moveForward = moveVertical ? forward : (Vector3(forward.x, 0.0, forward.z)..normalize());
    var alongForward = _moveInput.y;
    var alongRight = _moveInput.x;
    var alongUp = moveVertical ? _elevateInput : 0.0;
    if (_heldKeys.contains('KeyW')) alongForward += 1.0;
    if (_heldKeys.contains('KeyS')) alongForward -= 1.0;
    if (_heldKeys.contains('KeyD')) alongRight += 1.0;
    if (_heldKeys.contains('KeyA')) alongRight -= 1.0;
    if (moveVertical) {
      if (_heldKeys.contains('KeyE')) alongUp += 1.0;
      if (_heldKeys.contains('KeyQ')) alongUp -= 1.0;
    }
    final targetVelocity = Vector3.zero()
      ..addScaled(moveForward, alongForward)
      ..addScaled(right, alongRight)
      ..addScaled(Vector3(0.0, 1.0, 0.0), alongUp);
    final boosted = _boostInput || _heldKeys.contains('ShiftLeft') || _heldKeys.contains('ShiftRight');
    // Clamp rather than normalize, so an analog push keeps its magnitude while
    // key combinations still top out at full speed.
    final length2 = targetVelocity.length2;
    if (length2 > 1.0) targetVelocity.scale(1.0 / math.sqrt(length2));
    targetVelocity.scale(speed * (boosted ? boostMultiplier : 1.0));
    final moveR = settleResponse(movementSmoothing, dt);
    _velocity.addScaled(targetVelocity - _velocity, moveR);
    if (_velocity.length2 > 1e-12) _position.addScaled(_velocity, dt);

    node.lookAtFrom(_position, _position + forward);
  }
}

/// A third-person camera that eases toward following [followTarget], orbiting
/// it at [yaw] / [pitch] / [distance] and looking at a point [lookHeight] above
/// its origin. Drag orbits, scroll dollies.
///
/// Position and look point both ease each frame, so the camera trails a moving
/// target smoothly instead of rigidly. Pitch is clamped so the view stays
/// upright. The horizontal [forward] / [right] basis is exposed so movement
/// input can stay camera-relative (pressing forward walks away from the
/// camera whichever way it faces).
///
/// Attach it to a node that also carries a [CameraComponent]. Drive it with
/// a `CameraControls`, or call [orbitBy] / [dollyBy] directly.
class FollowCameraController extends CameraController {
  /// Creates a follow controller trailing [followTarget].
  FollowCameraController({
    this.followTarget,
    this.distance = 9.0,
    this.lookHeight = 1.4,
    this._yaw = 0.0,
    double pitch = 0.42,
    this.minPitch = -0.15,
    this.maxPitch = 1.3,
    this.minDistance = 0.5,
    this.maxDistance = double.infinity,
    this.rotateSpeed = math.pi,
    this.dollySpeed = 0.15,
    this.scrollSensitivity = 1 / 120,
    super.smoothing = 0.08,
  }) : _pitch = pitch.clamp(minPitch, maxPitch);

  /// The node to follow. Its world-space position drives the camera; null
  /// parks the camera around the origin.
  Node? followTarget;

  /// Distance from the look point to the camera.
  double distance;

  /// Height above the target's origin that the camera looks at.
  double lookHeight;

  /// Pitch clamp (radians).
  double minPitch;
  double maxPitch;

  /// Dolly distance clamp. [minDistance] must be > 0.
  double minDistance;
  double maxDistance;

  /// Radians of orbit per view-height of drag.
  double rotateSpeed;

  /// Proportional dolly rate (see [OrbitCameraController.dollySpeed]).
  double dollySpeed;

  /// Dolly steps per unit of scroll delta.
  double scrollSensitivity;

  double _yaw;
  double _pitch;
  final Vector3 _position = Vector3.zero();
  final Vector3 _target = Vector3.zero();
  bool _initialized = false;

  /// Orbit azimuth around the target (radians).
  double get yaw => _yaw;

  /// Orbit elevation (radians).
  double get pitch => _pitch;

  /// Unit horizontal direction the camera looks along (away from it).
  Vector3 get forward => Vector3(-math.sin(_yaw), 0.0, -math.cos(_yaw));

  /// Unit horizontal direction to the camera's right.
  Vector3 get right => forward.cross(Vector3(0.0, 1.0, 0.0))..normalize();

  /// Rotates the orbit by [deltaYaw] and [deltaPitch] (radians); pitch clamps.
  void orbitBy(double deltaYaw, double deltaPitch) {
    _yaw += deltaYaw;
    _pitch = (_pitch + deltaPitch).clamp(minPitch, maxPitch);
  }

  /// Dollies toward ([amount] > 0) or away from the target, proportional to
  /// the current distance and clamped to the distance limits.
  void dollyBy(double amount) {
    distance = (distance * math.exp(-amount * dollySpeed)).clamp(
      minDistance,
      maxDistance,
    );
  }

  @override
  void handleDragUpdate(Vector2 delta) {
    final k = rotateSpeed / viewportSize.height;
    orbitBy(-delta.x * k, -delta.y * k);
  }

  @override
  void handleScroll(double scrollDelta) => dollyBy(-scrollDelta * scrollSensitivity);

  @override
  bool get isMoving {
    final base = followTarget?.globalTransform.getTranslation() ?? Vector3.zero();
    final desired = _desiredPosition(base + Vector3(0.0, lookHeight, 0.0));
    return !_initialized || _position.distanceTo(desired) > distance * 1e-4;
  }

  @override
  void update(double deltaSeconds) {
    final base = followTarget?.globalTransform.getTranslation() ?? Vector3.zero();
    final lookAt = base + Vector3(0.0, lookHeight, 0.0);
    final desired = _desiredPosition(lookAt);
    if (!_initialized) {
      _position.setFrom(desired);
      _target.setFrom(lookAt);
      _initialized = true;
    } else {
      final r = smoothingResponse(clampDeltaSeconds(deltaSeconds));
      _position.addScaled(desired - _position, r);
      _target.addScaled(lookAt - _target, r);
    }
    node.lookAtFrom(_position, _target);
  }

  Vector3 _desiredPosition(Vector3 lookAt) {
    final horizontal = math.cos(_pitch) * distance;
    return lookAt +
        Vector3(math.sin(_yaw), 0.0, math.cos(_yaw)) * horizontal +
        Vector3(0.0, math.sin(_pitch) * distance, 0.0);
  }
}
