import 'package:jaspr/jaspr.dart';
import 'package:jaspr_scene/scene.dart';

/// Two spinning cubes, one from each kind of source.
class Cubes extends StatelessComponent {
  const Cubes({required this.variant, required this.playing, super.key});

  final String variant;
  final bool playing;

  @override
  Component build(BuildContext context) {
    final animations = [SceneAnimationSpec('Spin', playing: playing)];
    return .fragment([
      SceneNode(
        position: Vector3(0, 1.4, 4),
        rotation: Quaternion.axisAngle(Vector3(1, 0, 0), -0.34),
        components: _camera,
      ),
      SceneModel('models/cube.glb', variant: variant, animations: animations, position: Vector3(-1, 0, 0)),
      SceneModel.from(
        const BuiltModelSource('assets/cube.glb'),
        variant: variant,
        animations: animations,
        position: Vector3(1, 0, 0),
      ),
    ]);
  }

  static final _camera = [CameraComponent()];
}
