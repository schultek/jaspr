/// The components and engine objects that make up the content of a `SceneView`.
///
/// Only import this library on the client. It includes the whole engine, which can't run on the server.
///
/// This also exports the engine itself (`package:scene3d/scene.dart`).
/// The engine's `Component` class is available as [SceneComponent],
/// since Jaspr has a `Component` of its own.
library;

export 'package:scene3d/scene.dart' hide Component;
export 'package:vector_math/vector_math.dart' show Aabb3, Matrix3, Matrix4, Quaternion, Ray, Vector2, Vector3, Vector4;

export 'src/camera_controllers.dart';
export 'src/engine.dart' show SceneEngine;
export 'src/scene_anchor.dart' show SceneAnchor;
export 'src/scene_component.dart' show SceneComponent;
export 'src/scene_controls.dart' show OrbitControls, SceneControls;
export 'src/scene_model.dart'
    show BuiltModelSource, MemoryModelSource, SceneAnimationSpec, SceneModel, SceneModelSource, UrlModelSource;
export 'src/scene_nodes.dart' show SceneMesh, SceneNode, SceneNodeController, SceneNodeHost, SceneSubtree;
export 'src/scene_view.dart' show SceneScope;
