import 'dart:async';

import 'package:jaspr/dom.dart' show Styles;
import 'package:jaspr/jaspr.dart';
import 'package:meta/meta.dart' show internal;
import 'package:scene3d/scene.dart' hide Component;
import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;
import 'package:vector_math/vector_math.dart' show Ray, Vector2, Vector3;

import 'camera_controllers.dart';
import 'engine.dart';
import 'scene_render_mode.dart';
import 'scene_view_element.dart';
import 'view/driver.dart';
import 'view/driver_stub.dart' if (dart.library.js_interop) 'view/driver_web.dart' as platform;

/// Returns the camera for the current frame,
/// from the time [elapsed] since the view started drawing.
typedef SceneCameraBuilder = Camera Function(Duration elapsed);

/// Called before each frame with the total [elapsed] time
/// and the [deltaSeconds] since the previous frame.
typedef SceneTickCallback = void Function(Duration elapsed, double deltaSeconds);

/// Builds the content of a view whose engine failed to load with [error].
///
/// Calling [retry] tries to load it again.
typedef SceneErrorBuilder = Component Function(BuildContext context, Object error, VoidCallback retry);

/// Called when the user interacts with a scene.
typedef ScenePointerCallback = void Function(ScenePointerEvent event);

/// A pointer interaction with a scene.
class ScenePointerEvent {
  /// Creates a pointer event.
  const ScenePointerEvent({required this.position, required this.ray, required this.hit});

  /// The position of the pointer in CSS pixels, from the top left corner of the view.
  final Vector2 position;

  /// The ray from the camera through the pointer, in world space.
  final Ray ray;

  /// The closest object below the pointer, or null if there is none.
  final SceneRaycastHit? hit;

  /// The node below the pointer, or null if there is none.
  Node? get node => hit?.node;
}

/// Controls a [SceneView] from outside of the component tree.
class SceneViewController {
  SceneViewState? _state;

  /// Whether this controller belongs to a mounted view.
  bool get isAttached => _state != null;

  /// The scene of the view, or null while the engine is loading.
  Scene? get scene => _state?._scene;

  /// The camera that the last frame was drawn with.
  Camera? get camera => _state?._lastCamera;

  /// Draws at least one more frame in a view that uses [SceneRenderMode.onDemand].
  void requestFrame() => _state?._requestFrame();
}

/// Renders a 3D scene to a `<canvas>` element.
///
/// The scene is described by the components that [builder] returns:
///
/// ```dart
/// SceneView(
///   styles: Styles(height: 400.px),
///   builder: (context) => [
///     OrbitControls(distance: 5),
///     SceneMesh(
///       geometry: CuboidGeometry(Vector3.all(1)),
///       material: PhysicallyBasedMaterial(),
///     ),
///   ],
/// )
/// ```
///
/// The [builder] only runs in the browser and after the engine has loaded, since geometries
/// and textures need the GPU. Create such objects in the state of a component below the view,
/// and not in the component that contains the view.
///
/// On a site that also renders on the server, import the components of the scene only on the web
/// with `@Import.onWeb`. The server then doesn't have to compile the engine.
///
/// On the server and until the scene has loaded, the view shows its [fallback].
///
/// Components in [builder] that render HTML are placed over the canvas.
///
/// The view needs a height, either from its [styles] or [classes] or from its parent.
class SceneView extends StatefulComponent {
  /// Creates a view that renders a scene.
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

  /// Builds the components that describe the content of the scene.
  final List<Component> Function(BuildContext context)? builder;

  /// Called once with the scene before it is first drawn.
  ///
  /// Use it for settings that have no property on this component,
  /// such as [Scene.environment] and [Scene.toneMapping].
  final void Function(Scene scene)? onCreated;

  /// Returns the camera for each frame.
  ///
  /// By default, the view uses the first [CameraComponent] in the scene, such as the one of an `OrbitControls`.
  final SceneCameraBuilder? cameraBuilder;

  /// Controls this view from outside of the component tree.
  final SceneViewController? controller;

  /// The strength of the light that comes from the environment.
  final double environmentIntensity;

  /// The exposure of the camera.
  final double exposure;

  /// When the view draws frames. A view outside of the viewport never does.
  final SceneRenderMode renderMode;

  /// The number of rendered pixels per CSS pixel. Defaults to the pixel ratio of the display.
  final double? pixelRatio;

  /// Called before each frame.
  final SceneTickCallback? onTick;

  /// Called when the user clicks on the view, but not at the end of a drag.
  final ScenePointerCallback? onClick;

  /// Called when the pointer moves over the view.
  final ScenePointerCallback? onPointerMove;

  /// Shown over the canvas on the server, and until the scene is on screen and its first models have loaded.
  final Component? fallback;

  /// Builds what to show when the engine fails to load, such as in a browser without WebGL2.
  ///
  /// By default, the view keeps showing its [fallback].
  final SceneErrorBuilder? errorBuilder;

  /// Describes the scene for screen readers.
  final String? label;

  /// The id of the element that contains the canvas.
  final String? id;

  /// The CSS classes of the element that contains the canvas.
  final String? classes;

  /// The styles of the element that contains the canvas.
  final Styles? styles;

  /// Additional attributes of the element that contains the canvas.
  final Map<String, String>? attributes;

  @override
  State<SceneView> createState() => SceneViewState();
}

/// The state of a [SceneView].
@internal
class SceneViewState extends State<SceneView> {
  static final Camera _defaultCamera = PerspectiveCamera();

  // A click that moved further than this many pixels is a drag.
  static const double _dragThreshold = 5;

  final GlobalNodeKey<web.HTMLCanvasElement> _canvasKey = GlobalNodeKey();
  final ResourceGroup _childLoads = ResourceGroup();
  final ValueNotifier<Duration> _elapsed = ValueNotifier(Duration.zero);
  final ChangeNotifier _frame = _FrameNotifier();

  Scene? _scene;
  Object? _error;
  bool _revealed = false;

  web.HTMLCanvasElement? _canvas;
  SceneCanvas? _sceneCanvas;
  void Function()? _stopObserving;
  final List<(String, JSFunction)> _listeners = [];

  Camera? _lastCamera;
  CameraController? _attachedControls;

  bool _visible = true;
  bool _frameRequested = true;
  bool _isUpdating = false;
  int? _animationFrame;
  double? _lastFrameTime;

  @override
  void initState() {
    super.initState();
    component.controller?._state = this;
    if (kIsWeb) _load();
  }

  Future<void> _load() async {
    try {
      await SceneEngine.ensureInitialized();
    } catch (error, stackTrace) {
      if (!mounted) return;
      setState(() => _error = error);
      if (component.errorBuilder == null) {
        // Nobody else learns about the error, so let it reach the console.
        Zone.current.handleUncaughtError(error, stackTrace);
      }
      return;
    }
    if (!mounted) return;

    final scene = Scene();
    _applySettings(scene);
    component.onCreated?.call(scene);
    scene.repaintRequested.addListener(_requestFrame);

    setState(() {
      _error = null;
      _scene = scene;
    });
    // The components of the scene mount with the next build.
    context.binding.addPostFrameCallback(_start);
  }

  void _retry() {
    if (_error == null) return;
    setState(() => _error = null);
    _load();
  }

  void _start() {
    if (!mounted || _scene == null || _canvas != null) return;
    final canvas = _canvas = _canvasKey.currentNode!;
    _sceneCanvas = platform.createSceneCanvas(canvas);
    _stopObserving = platform.observeVisibility(canvas, (visible) {
      _visible = visible;
      if (visible) _requestFrame();
    });
    _applyControls();
    _listen();
    _scheduleFrame();
  }

  void _applySettings(Scene scene) {
    scene
      ..environmentIntensity = component.environmentIntensity
      ..exposure = component.exposure;
  }

  // ===== Frames =====

  void _requestFrame() {
    // The current frame already shows what changes during its update.
    if (_isUpdating) return;
    _frameRequested = true;
    _scheduleFrame();
  }

  void _scheduleFrame() {
    if (_animationFrame != null || _canvas == null || !_visible) return;
    _animationFrame = web.window.requestAnimationFrame(_onAnimationFrame.toJS);
  }

  void _onAnimationFrame(JSNumber timestamp) {
    _animationFrame = null;
    final scene = _scene;
    final canvas = _canvas;
    if (!mounted || scene == null || canvas == null) return;

    final time = timestamp.toDartDouble;
    final last = _lastFrameTime;
    // After a pause, continue from where the view stopped.
    final delta = last == null ? 0.0 : ((time - last) / 1000).clamp(0.0, 0.25);
    _lastFrameTime = time;

    if (canvas.clientWidth > 0 && canvas.clientHeight > 0) {
      _frameRequested = false;
      _isUpdating = true;
      final Camera camera;
      try {
        _elapsed.value += Duration(microseconds: (delta * 1e6).round());
        component.onTick?.call(_elapsed.value, delta);
        _attachedControls?.viewportSize = _viewSize;
        // Advance the scene by the time of the view, so that it stands still while nothing is drawn.
        scene.update(delta);
        camera = _lastCamera = _resolveCamera(scene);
      } finally {
        _isUpdating = false;
      }
      _sceneCanvas!.present(scene, camera, pixelRatio: component.pixelRatio);
      (_frame as _FrameNotifier).notify();
      if (!_revealed && _sceneCanvas!.framesShown > 0 && _childLoads.isReady) {
        setState(() => _revealed = true);
      }
    }

    // Keep drawing until the scene is on screen, since its shaders can still be loading.
    if (component.renderMode == SceneRenderMode.continuous || _frameRequested || !_revealed || _isAnimating(scene)) {
      _scheduleFrame();
    } else {
      _lastFrameTime = null;
    }
  }

  // The engine keeps this internal, but there is no public way to know whether an animation plays.
  // ignore: invalid_use_of_internal_member
  bool _isAnimating(Scene scene) => scene.needsContinuousTick || (_attachedControls?.isMoving ?? false);

  Size2D get _viewSize => Size2D(_canvas!.clientWidth.toDouble(), _canvas!.clientHeight.toDouble());

  Camera _resolveCamera(Scene scene) {
    return component.cameraBuilder?.call(_elapsed.value) ?? scene.camera ?? _defaultCamera;
  }

  // ===== Input =====

  /// Lets [controls] handle the input of the view, or nothing if it is null.
  @internal
  void setControls(CameraController? controls) {
    if (identical(controls, _attachedControls)) return;
    _attachedControls?.releaseInput();
    _attachedControls = controls;
    _applyControls();
    _requestFrame();
  }

  /// Stops [controls] from handling input, unless others have replaced it already.
  @internal
  void removeControls(CameraController controls) {
    if (identical(controls, _attachedControls)) setControls(null);
  }

  void _applyControls() {
    final canvas = _canvas;
    if (canvas == null) return;
    if (_attachedControls != null) {
      // Without this, the browser scrolls the page instead of sending the touches.
      canvas.style.touchAction = 'none';
      // Only a focused element receives keyboard events.
      canvas.tabIndex = 0;
    } else {
      canvas.style.touchAction = '';
      canvas.removeAttribute('tabindex');
    }
  }

  void _on<E extends web.Event>(String type, void Function(E event) handler) {
    final listener = ((web.Event event) => handler(event as E)).toJS;
    _listeners.add((type, listener));
    // Not passive, since the wheel would otherwise also scroll the page.
    _canvas!.addEventListener(type, listener, web.AddEventListenerOptions(passive: false));
  }

  void _listen() {
    final pointers = <int, Vector2>{};
    var travelled = 0.0;

    // Not from `clientX`, which `package:web` reads as an integer although pointer events have fractions.
    Vector2 positionOf(web.MouseEvent event) => Vector2(event.offsetX.toDouble(), event.offsetY.toDouble());

    _on<web.PointerEvent>('pointerdown', (event) {
      if (pointers.isEmpty) travelled = 0;
      pointers[event.pointerId] = positionOf(event);
      if (_attachedControls != null) _canvas!.setPointerCapture(event.pointerId);
    });

    _on<web.PointerEvent>('pointermove', (event) {
      final last = pointers[event.pointerId];
      if (last != null) {
        final position = positionOf(event);
        final delta = position - last;
        travelled += delta.length;

        if (pointers.length == 1) {
          pointers[event.pointerId] = position;
          // The secondary or the middle button.
          if (event.buttons & 6 != 0) {
            _control((controls) => controls.handleSecondaryDragUpdate(delta));
          } else {
            _control((controls) => controls.handleDragUpdate(delta));
          }
        } else if (pointers.length == 2) {
          final other = pointers.entries.firstWhere((p) => p.key != event.pointerId).value;
          final before = last.distanceTo(other);
          pointers[event.pointerId] = position;
          final scale = before == 0 ? 1.0 : position.distanceTo(other) / before;
          // The center between the pointers moves half as far as one of them.
          _control((controls) => controls.handleScaleUpdate(scale, delta * 0.5));
        }
      }
      if (component.onPointerMove case final callback?) {
        if (_pick(positionOf(event)) case final hit?) callback(hit);
      }
    });

    void release(web.PointerEvent event) => pointers.remove(event.pointerId);
    _on<web.PointerEvent>('pointerup', release);
    _on<web.PointerEvent>('pointercancel', release);
    _on<web.PointerEvent>('lostpointercapture', release);

    _on<web.MouseEvent>('click', (event) {
      if (travelled > _dragThreshold) return;
      if (component.onClick case final callback?) {
        if (_pick(positionOf(event)) case final hit?) callback(hit);
      }
    });

    _on<web.WheelEvent>('wheel', (event) {
      if (_attachedControls == null) return;
      event.preventDefault();
      // Firefox reports lines instead of pixels for some devices.
      final pixels = event.deltaMode == web.WheelEvent.DOM_DELTA_LINE ? event.deltaY * 40 : event.deltaY;
      _control((controls) => controls.handleScroll(pixels));
    });

    _on<web.Event>('contextmenu', (event) {
      if (_attachedControls != null) event.preventDefault();
    });

    void handleKey(web.KeyboardEvent event, {required bool isDown}) {
      if (event.ctrlKey || event.metaKey || event.altKey) return;
      final controls = _attachedControls;
      if (controls == null) return;
      if (controls.handleKeyEvent(event.code, isDown: isDown)) {
        event.preventDefault();
        _requestFrame();
      }
    }

    _on<web.KeyboardEvent>('keydown', (event) => handleKey(event, isDown: true));
    _on<web.KeyboardEvent>('keyup', (event) => handleKey(event, isDown: false));
    _on<web.Event>('blur', (_) => _attachedControls?.releaseInput());
  }

  void _control(void Function(CameraController controls) callback) {
    final controls = _attachedControls;
    if (controls == null) return;
    controls.viewportSize = _viewSize;
    callback(controls);
    _requestFrame();
  }

  ScenePointerEvent? _pick(Vector2 position) {
    final camera = _lastCamera;
    final scene = _scene;
    if (camera == null || scene == null) return null;
    final ray = camera.screenPointToRay(position, _viewSize);
    return ScenePointerEvent(position: position, ray: ray, hit: scene.raycast(ray));
  }

  // ===== Lifecycle =====

  @override
  void didUpdateComponent(SceneView oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!identical(component.controller, oldComponent.controller)) {
      if (oldComponent.controller?._state == this) oldComponent.controller!._state = null;
      component.controller?._state = this;
    }
    if (_scene case final scene?) {
      if (component.environmentIntensity != oldComponent.environmentIntensity ||
          component.exposure != oldComponent.exposure) {
        _applySettings(scene);
      }
      _requestFrame();
    }
  }

  @override
  void dispose() {
    if (component.controller?._state == this) component.controller!._state = null;
    if (_animationFrame case final frame?) web.window.cancelAnimationFrame(frame);
    _animationFrame = null;
    _stopObserving?.call();
    for (final (type, listener) in _listeners) {
      _canvas?.removeEventListener(type, listener);
    }
    _listeners.clear();
    _attachedControls?.releaseInput();
    _attachedControls = null;
    _canvas = null;
    _scene?.repaintRequested.removeListener(_requestFrame);
    _scene?.dispose();
    _scene = null;
    _elapsed.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    final scene = _scene;
    final error = _error;
    return SceneViewElement(
      canvasKey: _canvasKey,
      label: component.label,
      id: component.id,
      classes: component.classes,
      styles: component.styles,
      attributes: component.attributes,
      children: [
        if (error != null && component.errorBuilder != null)
          component.errorBuilder!(context, error, _retry)
        else if (!_revealed)
          ?component.fallback,
        if (scene != null)
          SceneScope(
            scene: scene,
            elapsed: _elapsed,
            frame: _frame,
            view: this,
            childLoads: _childLoads,
            child: Component.fragment(component.builder?.call(context) ?? const []),
          ),
      ],
    );
  }
}

class _FrameNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// Gives the components below a [SceneView] access to its scene.
class SceneScope extends InheritedComponent {
  /// Creates a scope for [scene].
  const SceneScope({
    required this.scene,
    required this.elapsed,
    @internal this.frame,
    @internal this.view,
    @internal this.childLoads,
    required super.child,
    super.key,
  });

  /// The scene that the closest [SceneView] renders.
  final Scene scene;

  /// The time since the view started drawing. It changes with each frame.
  final ValueListenable<Duration> elapsed;

  /// Notifies after each frame.
  @internal
  final Listenable? frame;

  /// The view that provides this scope.
  @internal
  final SceneViewState? view;

  /// The models that are loading below the view.
  @internal
  final ResourceGroup? childLoads;

  /// Returns the closest scope above [context], or null if there is none.
  static SceneScope? maybeOf(BuildContext context) => context.dependOnInheritedComponentOfExactType<SceneScope>();

  /// Returns the scene of the closest [SceneView] above [context].
  static Scene of(BuildContext context) {
    final scope = maybeOf(context);
    if (scope == null) throw StateError('There is no SceneView above this component.');
    return scope.scene;
  }

  @override
  bool updateShouldNotify(SceneScope oldComponent) =>
      !identical(scene, oldComponent.scene) || !identical(elapsed, oldComponent.elapsed);
}

/// Access to the last drawn camera and the size of a view, for internal use by this package.
extension SceneViewGeometry on SceneViewState {
  /// Returns where [camera] of the last frame sees [point], in CSS pixels, or null if it is behind the camera.
  Vector2? project(Vector3 point) {
    if (_canvas == null) return null;
    return _lastCamera?.worldToScreen(point, _viewSize);
  }
}
