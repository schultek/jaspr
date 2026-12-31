import 'dart:math';
import 'dart:typed_data';

import 'package:jaspr/jaspr.dart';
import 'package:jaspr_scene/scene.dart';

import '../models/stone.dart';

/// A gem in orbiting shards.
class GemScene extends StatefulComponent {
  const GemScene({required this.stone, super.key});

  final Stone stone;

  @override
  State<GemScene> createState() => _GemSceneState();
}

class _GemSceneState extends State<GemScene> {
  final _camera = OrbitCameraController(
    distance: 7,
    polar: 0.18,
    minDistance: 5,
    maxDistance: 10,
    minPolar: -0.4,
    maxPolar: 1,
    smoothing: 0.5,
  );

  @override
  Component build(BuildContext context) {
    return .fragment([
      CameraControls(controller: _camera),
      Gem(stone: component.stone),
      Shards(stone: component.stone),
    ]);
  }
}

extension on Stone {
  /// The color as the engine expects it, with linear channels.
  Vector4 get linearColor {
    double channel(int start) => pow(int.parse(color.substring(start, start + 2), radix: 16) / 255, 2.2).toDouble();
    return Vector4(channel(1), channel(3), channel(5), 1);
  }
}

/// Turns and lifts the node it is attached to.
class _Float extends SceneComponent {
  double _time = 0;

  @override
  void update(double deltaSeconds) {
    _time += deltaSeconds;
    node.localTransform = Matrix4.translation(Vector3(0, sin(_time * 0.9) * 0.12, 0))
      ..rotateY(_time * 0.35)
      ..rotateZ(0.18);
  }
}

/// The stone in the center, with a color that fades when [stone] changes.
class Gem extends StatefulComponent {
  const Gem({required this.stone, super.key});

  final Stone stone;

  @override
  State<Gem> createState() => _GemState();
}

class _GemState extends State<Gem> {
  final _float = _Float();
  final _geometry = _cutGem(sides: 8);
  // The definition lists the effects in use, for the engine to load only their shaders.
  final _material = PhysicallyBasedMaterial(
    definition: FmatMaterial.define(
      PhysicallyBasedMaterial.source,
      features: const {PhysicallyBasedFeature.clearcoat, PhysicallyBasedFeature.iridescence},
    ),
  );
  late final _fade = _Fade(_material, component.stone);
  final _key = DirectionalLightComponent.aimed(DirectionalLight(intensity: 2.2), Vector3(-0.6, -0.9, -0.5));
  final _rim = DirectionalLightComponent.aimed(DirectionalLight(intensity: 1.6), Vector3(0.9, 0.4, -0.3));

  @override
  void didUpdateComponent(Gem oldComponent) {
    super.didUpdateComponent(oldComponent);
    _fade.stone = component.stone;
  }

  @override
  Component build(BuildContext context) {
    return .fragment([
      SceneNode(components: [_key]),
      SceneNode(components: [_rim]),
      SceneMesh(geometry: _geometry, material: _material, components: [_float, _fade]),
    ]);
  }
}

/// Eases a material toward the look of a stone.
class _Fade extends SceneComponent {
  _Fade(this.material, this.stone) {
    _apply(1);
  }

  final PhysicallyBasedMaterial material;
  Stone stone;

  void _apply(double t) {
    double mix(double from, double to) => from + (to - from) * t;
    material
      ..baseColorFactor = material.baseColorFactor + (stone.linearColor - material.baseColorFactor) * t
      ..metallicFactor = mix(material.metallicFactor, stone.metallic)
      ..roughnessFactor = mix(material.roughnessFactor, stone.roughness)
      ..clearcoat = mix(material.clearcoat, stone.clearcoat)
      ..iridescence = mix(material.iridescence, stone.iridescence);
  }

  @override
  void update(double deltaSeconds) => _apply(1 - exp(-deltaSeconds * 5));
}

/// Hundreds of small glowing stones in orbit, drawn in a single call.
class Shards extends StatefulComponent {
  const Shards({required this.stone, super.key});

  final Stone stone;

  @override
  State<Shards> createState() => _ShardsState();
}

class _ShardsState extends State<Shards> {
  late final _orbit = _Orbit(component.stone);

  @override
  void didUpdateComponent(Shards oldComponent) {
    super.didUpdateComponent(oldComponent);
    _orbit.stone = component.stone;
  }

  @override
  Component build(BuildContext context) {
    return SceneNode(components: [_orbit.mesh, _orbit]);
  }
}

class _Orbit extends SceneComponent {
  _Orbit(this.stone) : _material = PhysicallyBasedMaterial()..roughnessFactor = 0.3 {
    final random = Random(7);
    for (var i = 0; i < 420; i++) {
      _shards.add((
        angle: random.nextDouble() * 2 * pi,
        radius: 2.6 + pow(random.nextDouble(), 1.4) * 2.2,
        height: (random.nextDouble() - 0.5) * 0.5,
        size: 0.01 + pow(random.nextDouble(), 5) * 0.06,
        speed: 0.08 + random.nextDouble() * 0.12,
      ));
      _instances.addInstance(Matrix4.identity());
    }
  }

  Stone stone;
  final PhysicallyBasedMaterial _material;
  final _shards = <({double angle, double radius, double height, double size, double speed})>[];
  late final _instances = InstancedMesh(geometry: _cutGem(sides: 5), material: _material);
  late final mesh = InstancedMeshComponent(_instances);
  double _time = 0;

  @override
  void update(double deltaSeconds) {
    _time += deltaSeconds;
    final glow = _material.emissiveFactor;
    _material
      ..emissiveFactor = glow + (stone.linearColor - glow) * (1 - exp(-deltaSeconds * 5))
      ..emissiveStrength = 2.2;
    for (final (i, shard) in _shards.indexed) {
      final angle = shard.angle + _time * shard.speed;
      final x = cos(angle) * shard.radius;
      final z = sin(angle) * shard.radius;
      _instances.setInstanceTransform(
        i,
        Matrix4.compose(
          // Tilt the ring toward the camera.
          Vector3(x, shard.height + x * 0.22 + z * 0.12 + sin(_time + shard.angle * 3) * 0.05, z),
          Quaternion.axisAngle(Vector3(0.3, 1, 0.2).normalized(), angle * 5),
          Vector3.all(shard.size),
        ),
      );
    }
  }
}

/// Creates a gem in a brilliant cut, with flat facets.
Geometry _cutGem({required int sides}) {
  List<Vector3> ring(double radius, double height, {double offset = 0, int count = 1}) => [
    for (var i = 0; i < sides * count; i++)
      Vector3(
        cos((i + offset) * 2 * pi / (sides * count)) * radius,
        height,
        sin((i + offset) * 2 * pi / (sides * count)) * radius,
      ),
  ];

  final table = ring(0.85, 0.85);
  final crown = ring(1.3, 0.55, offset: 0.5);
  final girdleTop = ring(1.55, 0.12, count: 2);
  final girdleBottom = ring(1.55, 0.02, count: 2);
  final pavilion = ring(0.8, -0.8, offset: 0.5);
  final top = Vector3(0, 0.85, 0);
  final tip = Vector3(0, -1.6, 0);

  final positions = <double>[];
  final normals = <double>[];
  void facet(Vector3 a, Vector3 b, Vector3 c) {
    var normal = (b - a).cross(c - a)..normalize();
    // The gem is convex around its origin, so its facets point away from there.
    final outward = normal.dot(a + b + c) > 0;
    if (!outward) normal = -normal;
    for (final vertex in outward ? [a, b, c] : [a, c, b]) {
      positions.addAll(vertex.storage);
      normals.addAll(normal.storage);
    }
  }

  for (var i = 0; i < sides; i++) {
    final next = (i + 1) % sides;
    final previous = (i + sides - 1) % sides;
    final edge = 2 * i;
    final middle = edge + 1;
    final last = (edge + 2) % (2 * sides);
    facet(top, table[i], table[next]);
    facet(table[i], crown[i], table[next]);
    facet(table[i], crown[previous], crown[i]);
    facet(crown[previous], crown[i], girdleTop[edge]);
    facet(crown[i], girdleTop[edge], girdleTop[middle]);
    facet(crown[i], girdleTop[middle], girdleTop[last]);
    for (final (a, b) in [(edge, middle), (middle, last)]) {
      facet(girdleTop[a], girdleBottom[a], girdleTop[b]);
      facet(girdleTop[b], girdleBottom[a], girdleBottom[b]);
      facet(girdleBottom[a], girdleBottom[b], pavilion[i]);
    }
    facet(girdleBottom[last], pavilion[i], pavilion[next]);
    facet(pavilion[i], pavilion[next], tip);
  }
  return MeshGeometry.fromArrays(positions: Float32List.fromList(positions), normals: Float32List.fromList(normals));
}
