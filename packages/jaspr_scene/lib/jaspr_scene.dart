/// Realtime 3D scenes for Jaspr, powered by the Flutter Scene engine.
///
/// This library works on both the server and the client. It only contains the [SceneView],
/// and the server's version of it doesn't import the engine.
///
/// The content of a scene comes from `package:jaspr_scene/scene.dart`.
/// On a site that renders on the server, import the components that use it with `@Import.onWeb`.
library;

export 'src/reduced_motion_policy.dart' show ReducedMotionPolicy;
export 'src/scene_render_mode.dart' show SceneRenderMode;
export 'src/scene_view.dart'
    if (dart.library.io) 'src/scene_view_server.dart'
    show
        SceneCameraBuilder,
        SceneErrorBuilder,
        SceneLoadingBuilder,
        ScenePointerCallback,
        ScenePointerEvent,
        SceneTickCallback,
        SceneView,
        SceneViewController;
