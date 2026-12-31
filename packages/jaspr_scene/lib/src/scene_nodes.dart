// Ported from flutter_scene (https://github.com/bdero/flutter_scene).
// Copyright (c) 2023 Brandon DeRosier. See THIRD_PARTY_NOTICES.md for the license.

import 'package:jaspr/jaspr.dart';
import 'package:scene3d/scene.dart' hide Component;
import 'package:vector_math/vector_math.dart' show Matrix4, Quaternion, Vector3;

import 'scene_component.dart';
import 'scene_model.dart';
import 'scene_view.dart';

/// Grants imperative access to the [Node] managed by a scene component.
///
/// Attach one to a [SceneNode], [SceneMesh], or [SceneModel] and read [node]
/// to raycast against it, follow it with a camera, or drive per-frame motion.
/// Null while the component is unmounted. For [SceneModel] the node is the
/// wrapper the imported content mounts under once loaded.
///
/// Writes are subject to the ownership rule: do not set properties the
/// owning component also declares (they are overwritten on its next build).
/// A controller may be attached to at most one component at a time.
class SceneNodeController {
  SceneNodeLifecycle? _state;

  /// The managed node, or null while the owning component is unmounted.
  Node? get node => _state?.node;
}

/// Provides the parent [Node] that descendant scene components attach to.
class SceneParentScope extends InheritedComponent {
  const SceneParentScope({required this.parent, required super.child});

  final Node parent;

  @override
  bool updateShouldNotify(SceneParentScope oldComponent) => !identical(parent, oldComponent.parent);
}

/// Resolves the node new scene components should attach under: the nearest
/// [SceneParentScope], else the enclosing [SceneView]'s scene root.
Node resolveSceneParent(BuildContext context) {
  final scope = context.dependOnInheritedComponentOfExactType<SceneParentScope>();
  if (scope != null) return scope.parent;
  final sceneScope = SceneScope.maybeOf(context);
  if (sceneScope != null) return sceneScope.scene.root;
  throw StateError(
    'Scene components must be placed below a SceneView (or a SceneSubtree with an explicit parent). '
    'No SceneScope or scene parent was found above this component.',
  );
}

/// Mounts declarative scene components under an app-owned [Node].
///
/// This is the bridge from an imperative scene to declarative subtrees: place
/// it anywhere below a [SceneView] and its [children] attach under [parent]
/// (or the scene root when [parent] is null). The same scene components work
/// unchanged under either root mode.
///
/// ```dart
/// SceneView(
///   scene,
///   children: [
///     SceneSubtree(
///       parent: markerAnchor,
///       children: [SceneMesh(geometry: g, material: m)],
///     ),
///   ],
/// )
/// ```
class SceneSubtree extends StatelessComponent {
  const SceneSubtree({super.key, this.parent, this.children = const []});

  /// The node the [children] attach under. When null, the enclosing scene's
  /// root.
  final Node? parent;

  /// Scene components describing the subtree.
  final List<Component> children;

  @override
  Component build(BuildContext context) {
    return SceneParentScope(
      parent: parent ?? resolveSceneParent(context),
      child: Component.fragment(children),
    );
  }
}

/// The shared props of the node-managing scene components ([SceneNode],
/// [SceneMesh], [SceneModel]), so the lifecycle mixin diffs them in one
/// place and a new prop cannot be forgotten in one component's diff.
abstract class SceneNodeBase extends StatefulComponent {
  const SceneNodeBase({
    super.key,
    this.name,
    this.position,
    this.rotation,
    this.scale,
    this.transform,
    this.visible = true,
    this.components = const [],
    this.controller,
    this.children = const [],
  }) : assert(
         transform == null || (position == null && rotation == null && scale == null),
         'Provide either transform or position/rotation/scale, not both.',
       );

  /// The node's name, for lookups and debugging. Defaults to ''.
  final String? name;

  /// Local translation. Identity when null.
  final Vector3? position;

  /// Local rotation. Identity when null.
  final Quaternion? rotation;

  /// Local scale. One when null.
  final Vector3? scale;

  /// Full local transform. Mutually exclusive with the decomposed props.
  final Matrix4? transform;

  /// Whether the node (and its subtree) renders.
  final bool visible;

  /// Engine-side behavior attached to the node. Diffed by identity: keep a
  /// component instance stable across rebuilds to keep its state.
  final List<SceneComponent> components;

  /// Imperative handle to the managed node.
  final SceneNodeController? controller;

  /// Scene components describing this node's children.
  final List<Component> children;
}

/// The shared engine-node lifecycle behind [SceneNode], [SceneMesh], and
/// [SceneModel]: creates the node, keeps it attached under the parent
/// resolved from context, applies transform/component/controller diffs, and
/// detaches on removal.
///
/// Transform props are diffed with the vector_math value equality the types
/// define; mutating one after passing it to a component is undefined behavior,
/// matching Flutter's rule for collection props.
mixin SceneNodeLifecycle<T extends SceneNodeBase> on State<T> {
  /// The node this component manages.
  final Node node = Node();
  Node? _attachedTo;
  List<SceneComponent> _declaredComponents = const [];
  List<SceneComponent> _appliedComponents = const [];
  SceneNodeController? _controller;

  /// The hosted child components; [SceneModel]'s state adds its
  /// placeholder/error subtrees.
  List<Component> get sceneChildren => component.children;

  @override
  void initState() {
    super.initState();
    node.name = component.name ?? '';
    _applyTransform();
    node.visible = component.visible;
    _syncComponents();
    _syncController();
  }

  void didUpdateProps(SceneNodeBase oldComponent) {
    if (component.name != oldComponent.name) {
      node.name = component.name ?? '';
    }
    if (component.transform != oldComponent.transform ||
        component.position != oldComponent.position ||
        component.rotation != oldComponent.rotation ||
        component.scale != oldComponent.scale) {
      _applyTransform();
    }
    if (component.visible != node.visible) {
      node.visible = component.visible;
    }
    _syncComponents();
    _syncController();
  }

  void _applyTransform() {
    final transform = component.transform;
    if (transform != null) {
      // Clone so later in-place mutation of the caller's matrix cannot skew
      // the node behind the diff's back.
      node.localTransform = transform.clone();
      return;
    }
    node.localTransform = Matrix4.compose(
      component.position ?? Vector3.zero(),
      component.rotation ?? Quaternion.identity(),
      component.scale ?? Vector3.all(1.0),
    );
  }

  /// Identity-diffs the declared component list against what is attached:
  /// removed instances detach, added instances attach. Order changes alone
  /// are ignored (attach order is not semantic). An unchanged list instance
  /// (the common rebuild) skips the scan entirely.
  void _syncComponents() {
    final declared = component.components;
    if (identical(declared, _declaredComponents)) return;
    _declaredComponents = declared;
    for (final c in _appliedComponents) {
      if (!declared.any((other) => identical(other, c))) {
        node.removeComponent(c);
      }
    }
    for (final c in declared) {
      if (!_appliedComponents.any((other) => identical(other, c))) {
        node.addComponent(c);
      }
    }
    _appliedComponents = List.of(declared);
  }

  void _syncController() {
    final controller = component.controller;
    if (identical(controller, _controller)) return;
    if (identical(_controller?._state, this)) {
      _controller?._state = null;
    }
    _controller = controller;
    controller?._state = this;
  }

  /// Attaches the node under the parent resolved from context, moving it if
  /// the parent changed. Called from build, where inherited dependencies are
  /// registered, so scope changes rebuild us and re-sync.
  void _syncParent(BuildContext context) {
    final parent = resolveSceneParent(context);
    if (identical(parent, _attachedTo)) return;
    _detach();
    parent.add(node);
    _attachedTo = parent;
  }

  void _detach() {
    final attachedTo = _attachedTo;
    if (attachedTo != null) {
      attachedTo.remove(node);
      _attachedTo = null;
    }
  }

  @override
  void deactivate() {
    // Leave the scene while off the element tree; build re-attaches on
    // reinsertion (GlobalKey moves), dispose follows otherwise.
    _detach();
    super.deactivate();
  }

  @override
  void dispose() {
    // Detach the declared components so their onDetach cleanup runs and the
    // instances are reusable (a stable component instance declared by a
    // conditional subtree must attach again on the next mount).
    for (final c in _appliedComponents) {
      node.removeComponent(c);
    }
    _appliedComponents = const [];
    _declaredComponents = const [];
    if (identical(_controller?._state, this)) {
      _controller?._state = null;
    }
    super.dispose();
  }

  Component buildHost(BuildContext context) {
    _syncParent(context);
    return SceneParentScope(
      parent: node,
      child: Component.fragment(sceneChildren),
    );
  }
}

/// A declarative [Node]: a transform in the scene graph, described in
/// `build()`.
///
/// The component owns a retained engine [Node]; rebuilding with changed
/// properties applies only the differences, and removing the component detaches
/// the node. Give it [children] to describe a subtree, [components] for
/// engine-side behavior, and a [controller] for imperative access.
///
/// Provide the transform either decomposed ([position], [rotation], [scale])
/// or as a full [transform] matrix, not both. Transform props are treated as
/// immutable values; do not mutate a vector after passing it (pass a new one
/// instead). For motion every frame, prefer a [SceneComponent] or a
/// [SceneNodeController] over rebuilding, so no components rebuild per frame.
///
/// ```dart
/// SceneNode(
///   position: Vector3(0, 1, 0),
///   components: [SpinComponent()],
///   children: [SceneMesh(geometry: geometry, material: material)],
/// )
/// ```
class SceneNode extends SceneNodeBase {
  const SceneNode({
    super.key,
    super.name,
    super.position,
    super.rotation,
    super.scale,
    super.transform,
    super.visible,
    super.components,
    super.controller,
    super.children,
  });

  @override
  State<SceneNode> createState() => _SceneNodeState();
}

class _SceneNodeState extends State<SceneNode> with SceneNodeLifecycle<SceneNode> {
  @override
  void didUpdateComponent(SceneNode oldComponent) {
    super.didUpdateComponent(oldComponent);
    didUpdateProps(oldComponent);
  }

  @override
  Component build(BuildContext context) => buildHost(context);
}

/// A declarative mesh node: [SceneNode] plus a [Geometry] and [Material].
///
/// The [geometry] and [material] are engine objects diffed by identity, so
/// the mesh is only reassigned when a different instance is passed. Create
/// them once (for example in `initState` or a field) rather than per build;
/// constructing new GPU resources every rebuild is the main performance
/// hazard of the declarative layer.
///
/// ```dart
/// SceneMesh(
///   geometry: CuboidGeometry(Vector3(1, 1, 1)),
///   material: PhysicallyBasedMaterial(),
///   position: Vector3(0, 1, 0),
/// )
/// ```
class SceneMesh extends SceneNodeBase {
  const SceneMesh({
    super.key,
    required this.geometry,
    required this.material,
    super.name,
    super.position,
    super.rotation,
    super.scale,
    super.transform,
    super.visible,
    super.components,
    super.controller,
    super.children,
  });

  /// The vertex data to draw.
  final Geometry geometry;

  /// The material shading [geometry].
  final Material material;

  @override
  State<SceneMesh> createState() => _SceneMeshState();
}

class _SceneMeshState extends State<SceneMesh> with SceneNodeLifecycle<SceneMesh> {
  @override
  void initState() {
    super.initState();
    node.mesh = Mesh(component.geometry, component.material);
  }

  @override
  void didUpdateComponent(SceneMesh oldComponent) {
    super.didUpdateComponent(oldComponent);
    didUpdateProps(oldComponent);
    if (!identical(component.geometry, oldComponent.geometry) ||
        !identical(component.material, oldComponent.material)) {
      node.mesh = Mesh(component.geometry, component.material);
    }
  }

  @override
  Component build(BuildContext context) => buildHost(context);
}

/// Mounts an app-owned [Node] subtree inside a declarative tree.
///
/// The inverse bridge to [SceneSubtree]: the declarative tree decides where
/// [node] hangs (wrap in a [SceneNode] to position it), while the application
/// owns everything inside it, imported models, procedurally generated
/// content, nodes shared with other systems. The component attaches [node] on
/// mount and detaches it on removal; it never modifies or disposes the
/// node's contents.
///
/// The node must not be attached anywhere else while hosted.
class SceneNodeHost extends StatefulComponent {
  const SceneNodeHost({super.key, required this.node});

  /// The app-owned subtree to mount.
  final Node node;

  @override
  State<SceneNodeHost> createState() => _SceneNodeHostState();
}

class _SceneNodeHostState extends State<SceneNodeHost> {
  Node? _attachedTo;

  void _syncParent(BuildContext context) {
    final parent = resolveSceneParent(context);
    if (identical(parent, _attachedTo)) return;
    _detach(component.node);
    parent.add(component.node);
    _attachedTo = parent;
  }

  void _detach(Node node) {
    final attachedTo = _attachedTo;
    if (attachedTo != null) {
      attachedTo.remove(node);
      _attachedTo = null;
    }
  }

  @override
  void didUpdateComponent(SceneNodeHost oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!identical(component.node, oldComponent.node)) {
      _detach(oldComponent.node);
    }
  }

  @override
  void deactivate() {
    _detach(component.node);
    super.deactivate();
  }

  @override
  Component build(BuildContext context) {
    _syncParent(context);
    return const Component.empty();
  }
}
