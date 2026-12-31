import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_scene/jaspr_scene.dart';

@Import.onWeb('../scenes/cubes.dart', show: [#Cubes])
import 'model_scene.imports.dart';

/// An animated model with materials to choose from.
@client
class ModelScene extends StatefulComponent {
  const ModelScene({super.key});

  @override
  State<ModelScene> createState() => _ModelSceneState();
}

class _ModelSceneState extends State<ModelScene> {
  String _variant = 'orange';
  bool _playing = true;

  @override
  Component build(BuildContext context) {
    return .fragment([
      SceneView(
        classes: 'scene',
        label: 'Two spinning cubes',
        loadingBuilder: (_, _) => const div(classes: 'loading', [.text('Loading the scene…')]),
        builder: (context) => [Cubes(variant: _variant, playing: _playing)],
      ),
      button(
        onClick: () => setState(() => _variant = _variant == 'orange' ? 'blue' : 'orange'),
        [const .text('Change color')],
      ),
      button(
        onClick: () => setState(() => _playing = !_playing),
        [.text(_playing ? 'Pause' : 'Play')],
      ),
    ]);
  }
}
