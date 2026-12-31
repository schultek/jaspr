import 'package:jaspr/jaspr.dart';
import 'package:jaspr_scene/scene.dart';

/// Spheres on a floor. The state keeps the geometries and materials between builds.
class Shapes extends StatefulComponent {
  const Shapes({required this.clicks, super.key});

  final int clicks;

  @override
  State<Shapes> createState() => _ShapesState();
}

class _ShapesState extends State<Shapes> {
  static final _colors = [
    Vector4(0.9, 0.1, 0.1, 1),
    Vector4(0.1, 0.7, 0.2, 1),
    Vector4(0.1, 0.3, 0.9, 1),
  ];

  final _camera = OrbitCameraController(polar: 0.35, azimuth: 0.4, minDistance: 3, maxDistance: 12);
  final _floor = PlaneGeometry(width: 8, depth: 8);
  final _floorMaterial = PhysicallyBasedMaterial()..roughnessFactor = 0.9;
  final _sphere = SphereGeometry(radius: 0.6);
  final _materials = [
    for (final color in _colors)
      PhysicallyBasedMaterial()
        ..baseColorFactor = color
        ..metallicFactor = 0
        ..roughnessFactor = 0.3,
  ];
  final _sun = DirectionalLightComponent.aimed(
    DirectionalLight(castsShadow: true, shadowMaxDistance: 20),
    Vector3(-0.4, -1, -0.35),
  );

  @override
  Component build(BuildContext context) {
    return .fragment([
      CameraControls(controller: _camera),
      SceneNode(components: [_sun]),
      SceneMesh(geometry: _floor, material: _floorMaterial),
      for (var i = 0; i < 3; i++)
        SceneMesh(
          name: 'Sphere $i',
          geometry: _sphere,
          material: _materials[(i + component.clicks) % 3],
          position: Vector3(-1.6 + 1.6 * i, 0.6, 0),
          children: [
            if (i == 1)
              SceneAnchor(
                position: Vector3(0, 0.9, 0),
                classes: 'label',
                child: Component.text('${component.clicks} clicks'),
              ),
          ],
        ),
    ]);
  }
}
