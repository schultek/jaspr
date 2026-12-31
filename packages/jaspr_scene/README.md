Realtime 3D scenes for [Jaspr](https://pub.dev/packages/jaspr), powered by the
[Flutter Scene](https://github.com/bdero/flutter_scene) engine. It renders with WebGL2 and doesn't need Flutter.

> **Experimental:** Both this package and the engine are young, so expect breaking changes.

```dart
// lib/scenes/cube_scene.dart
import 'package:jaspr_scene/scene.dart';

class CubeScene extends StatefulComponent {
  const CubeScene({super.key});

  @override
  State<CubeScene> createState() => _CubeSceneState();
}

class _CubeSceneState extends State<CubeScene> {
  final _camera = OrbitCameraController(distance: 4);

  @override
  Component build(BuildContext context) {
    return .fragment([
      CameraControls(controller: _camera),
      SceneModel('models/cube.glb', animations: const [SceneAnimationSpec('Spin')]),
    ]);
  }
}
```

```dart
// lib/components/cube.dart
import 'package:jaspr_scene/jaspr_scene.dart';

@Import.onWeb('../scenes/cube_scene.dart', show: [#CubeScene])
import 'cube.imports.dart';

@client
class Cube extends StatelessComponent {
  const Cube({super.key});

  @override
  Component build(BuildContext context) {
    return SceneView(
      styles: Styles(height: 400.px),
      loadingBuilder: (_, _) => const p([.text('Loading…')]),
      builder: (context) => [CubeScene()],
    );
  }
}
```

- **Declarative:** Describe nodes, meshes and models as components, and update them with `setState`.
- **Pre-rendered:** The page and the loading state are in the initial HTML, and the scene hydrates on top.
- **Mixed with HTML:** Attach labels and buttons to points in the scene with `SceneAnchor`.
- **Integrated:** Shaders and models build as part of `jaspr serve` and `jaspr build`.

See the [Documentation](https://docs.jaspr.site/going_further/scene) and the
[example](https://github.com/schultek/jaspr/tree/main/examples/scene).

The camera controllers and scene components are ported from `flutter_scene` by Brandon DeRosier.
See [THIRD_PARTY_NOTICES.md](https://github.com/schultek/jaspr/blob/main/packages/jaspr_scene/THIRD_PARTY_NOTICES.md).
