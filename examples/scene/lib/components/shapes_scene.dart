import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_scene/jaspr_scene.dart';

@Import.onWeb('../scenes/shapes.dart', show: [#Shapes])
import 'shapes_scene.imports.dart';

/// Shapes in different colors that change when clicked.
@client
class ShapesScene extends StatefulComponent {
  const ShapesScene({super.key});

  @override
  State<ShapesScene> createState() => _ShapesSceneState();
}

class _ShapesSceneState extends State<ShapesScene> {
  int _clicks = 0;

  @override
  Component build(BuildContext context) {
    return SceneView(
      classes: 'scene',
      label: 'Three spheres on a floor',
      renderMode: SceneRenderMode.onDemand,
      loadingBuilder: (_, _) => const div(classes: 'loading', [.text('Loading the scene…')]),
      errorBuilder: (context, error, retry) => div(classes: 'loading', [
        button(onClick: retry, [const .text('The scene failed to load. Try again')]),
      ]),
      onClick: (event) {
        final String name = event.node?.name ?? '';
        if (name.startsWith('Sphere')) setState(() => _clicks++);
      },
      builder: (context) => [Shapes(clicks: _clicks)],
    );
  }
}
