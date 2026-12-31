import 'package:jaspr_scene/scene.dart';
import 'package:test/test.dart';

Node _attach(CameraController controller) => Node()..addComponent(controller);

void _settle(CameraController controller) {
  for (var i = 0; i < 200; i++) {
    controller.update(1 / 60);
  }
}

Vector3 _positionOf(Node node) => node.globalTransform.getTranslation();

void main() {
  group('OrbitCameraController', () {
    test('starts in front of the target', () {
      final controller = OrbitCameraController(distance: 5, polar: 0);
      final node = _attach(controller);
      controller.update(0);
      expect(_positionOf(node).distanceTo(Vector3(0, 0, 5)), lessThan(1e-5));
    });

    test('orbits at a constant distance and comes to rest', () {
      final controller = OrbitCameraController(distance: 5)..viewportSize = const Size2D(400, 200);
      final node = _attach(controller);
      controller.update(0);
      expect(controller.isMoving, isFalse);

      controller.handleDragUpdate(Vector2(50, 10));
      expect(controller.isMoving, isTrue);
      _settle(controller);
      expect(controller.isMoving, isFalse);
      expect(_positionOf(node).x, lessThan(-1));
      expect(_positionOf(node).length, closeTo(5, 1e-3));
    });

    test('limits the distance', () {
      final controller = OrbitCameraController(distance: 5, minDistance: 2, maxDistance: 8);
      _attach(controller);
      controller.handleScroll(100000);
      _settle(controller);
      expect(controller.distance, closeTo(8, 1e-2));
      controller.handleScroll(-100000);
      _settle(controller);
      expect(controller.distance, closeTo(2, 1e-2));
    });

    test('pans with a secondary drag', () {
      final controller = OrbitCameraController(distance: 5, polar: 0)..viewportSize = const Size2D(100, 100);
      _attach(controller);
      controller.handleSecondaryDragUpdate(Vector2(10, 0));
      _settle(controller);
      expect(controller.target.x, closeTo(-0.5, 1e-2));
    });
  });

  group('FlyCameraController', () {
    test('moves while a key is held', () {
      final controller = FlyCameraController(position: Vector3.zero(), speed: 6);
      final node = _attach(controller);
      expect(controller.handleKeyEvent('KeyW', isDown: true), isTrue);
      expect(controller.handleKeyEvent('KeyP', isDown: true), isFalse);
      expect(controller.isMoving, isTrue);
      for (var i = 0; i < 60; i++) {
        controller.update(1 / 60);
      }
      expect(_positionOf(node).z, closeTo(-6, 1e-3));

      controller.handleKeyEvent('KeyW', isDown: false);
      controller.update(1 / 60);
      expect(controller.isMoving, isFalse);
    });

    test('stops when it loses the input', () {
      final controller = FlyCameraController();
      _attach(controller);
      controller.handleKeyEvent('KeyA', isDown: true);
      controller.releaseInput();
      expect(controller.isMoving, isFalse);
    });
  });

  test('FollowCameraController follows a node', () {
    final target = Node();
    final controller = FollowCameraController(followTarget: target, distance: 4, pitch: 0, lookHeight: 0);
    final node = _attach(controller);
    controller.update(0);
    expect(_positionOf(node).distanceTo(Vector3(0, 0, 4)), lessThan(1e-5));

    target.localTransform = Matrix4.translation(Vector3(3, 0, 0));
    expect(controller.isMoving, isTrue);
    _settle(controller);
    expect(_positionOf(node).distanceTo(Vector3(3, 0, 4)), lessThan(1e-2));
    expect(controller.isMoving, isFalse);
  });
}
