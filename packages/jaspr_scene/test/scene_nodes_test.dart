import 'dart:async';
import 'dart:typed_data';

import 'package:jaspr/jaspr.dart';
import 'package:jaspr_scene/scene.dart';
import 'package:jaspr_test/jaspr_test.dart';

/// Rebuilds the scene components that [build] returns, below a node without a view.
class _Host extends StatefulComponent {
  const _Host(this.root, this.build);

  final Node root;
  final List<Component> Function() build;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  void rebuild() => setState(() {});

  @override
  Component build(BuildContext context) => SceneSubtree(parent: component.root, children: component.build());
}

class _Behavior extends SceneComponent {
  int attached = 0;
  int detached = 0;

  @override
  void onAttach() => attached++;

  @override
  void onDetach() => detached++;
}

class _FakeSource extends SceneModelSource {
  _FakeSource(this.cacheKey, this.node);

  @override
  final String cacheKey;
  final Future<Node> Function() node;
  int loads = 0;

  @override
  Future<Uint8List> load() => throw UnimplementedError();

  @override
  Future<Node> createNode() {
    loads++;
    return node();
  }
}

List<String> _names(Node node) => [for (final child in node.children) child.name];

void main() {
  late Node root;
  late List<Component> Function() content;

  setUp(() => root = Node(name: 'root'));

  Future<void> Function() pump(ComponentTester tester) {
    tester.pumpComponent(_Host(root, () => content()));
    return () async {
      ((find.byType(_Host).evaluate().single as StatefulElement).state as _HostState).rebuild();
      await pumpEventQueue();
    };
  }

  group('SceneNode', () {
    testComponents('builds the scene graph without rendering any HTML', (tester) async {
      content = () => const [
        SceneNode(
          name: 'parent',
          children: [
            SceneNode(name: 'child', visible: false),
          ],
        ),
        SceneNode(name: 'sibling'),
      ];
      pump(tester);

      expect(_names(root), ['parent', 'sibling']);
      final child = root.children.first.children.single;
      expect(child.name, 'child');
      expect(child.visible, isFalse);
    });

    testComponents('keeps its node and applies changes', (tester) async {
      var position = Vector3(1, 2, 3);
      content = () => [SceneNode(name: 'node', position: position, scale: Vector3.all(2))];
      final rebuild = pump(tester);

      final node = root.children.single;
      expect(node.localTransform.getTranslation(), Vector3(1, 2, 3));
      expect(node.localTransform.getMaxScaleOnAxis(), closeTo(2, 1e-6));

      position = Vector3(4, 5, 6);
      await rebuild();
      expect(root.children.single, same(node));
      expect(node.localTransform.getTranslation(), Vector3(4, 5, 6));
    });

    testComponents('removes its node', (tester) async {
      var show = true;
      content = () => [
        if (show) const SceneNode(key: ValueKey('a'), name: 'a'),
        const SceneNode(key: ValueKey('b'), name: 'b'),
      ];
      final rebuild = pump(tester);
      expect(_names(root), ['a', 'b']);

      show = false;
      await rebuild();
      expect(_names(root), ['b']);
    });

    testComponents('moves its node with a global key', (tester) async {
      final key = GlobalKey();
      var inside = false;
      content = () => [
        SceneNode(
          key: const ValueKey('parent'),
          name: 'parent',
          children: [if (inside) SceneNode(key: key, name: 'moving')],
        ),
        if (!inside) SceneNode(key: key, name: 'moving'),
      ];
      final rebuild = pump(tester);
      final node = root.children.last;
      expect(node.name, 'moving');

      inside = true;
      await rebuild();
      expect(_names(root), ['parent']);
      expect(root.children.single.children.single, same(node));
    });

    testComponents('attaches and detaches components', (tester) async {
      final kept = _Behavior();
      final removed = _Behavior();
      var components = <SceneComponent>[kept, removed];
      content = () => [SceneNode(components: components)];
      final rebuild = pump(tester);
      expect((kept.attached, removed.attached), (1, 1));

      components = [kept];
      await rebuild();
      expect((kept.attached, kept.detached), (1, 0));
      expect(removed.detached, 1);

      content = () => const [];
      await rebuild();
      expect(kept.detached, 1);
    });

    testComponents('gives a controller access to the node', (tester) async {
      final controller = SceneNodeController();
      content = () => [SceneNode(name: 'node', controller: controller)];
      final rebuild = pump(tester);
      expect(controller.node, same(root.children.single));

      content = () => const [];
      await rebuild();
      expect(controller.node, isNull);
    });
  });

  testComponents('SceneNodeHost mounts a node of the app', (tester) async {
    final first = Node(name: 'first');
    final second = Node(name: 'second');
    var node = first;
    content = () => [SceneNodeHost(node: node)];
    final rebuild = pump(tester);
    expect(root.children, [first]);

    node = second;
    await rebuild();
    expect(root.children, [second]);

    content = () => const [];
    await rebuild();
    expect(root.children, isEmpty);
  });

  group('SceneModel', () {
    testComponents('shows a placeholder until the model has loaded', (tester) async {
      final loaded = Completer<Node>();
      final source = _FakeSource('placeholder', () => loaded.future);
      Node? reported;
      content = () => [
        SceneModel.from(
          source,
          name: 'model',
          placeholder: (_) => const SceneNode(name: 'placeholder'),
          onLoaded: (node) => reported = node,
        ),
      ];
      pump(tester);
      await pumpEventQueue();
      expect(_names(root.children.single), ['placeholder']);

      loaded.complete(Node(name: 'content'));
      await pumpEventQueue();
      expect(_names(root.children.single), ['content']);
      expect(reported, same(root.children.single.children.single));
    });

    testComponents('loads a shared model once', (tester) async {
      final template = Node(name: 'content');
      final source = _FakeSource('shared', () async => template);
      content = () => [SceneModel.from(source), SceneModel.from(source)];
      pump(tester);
      await pumpEventQueue();

      expect(source.loads, 1);
      final [a, b] = root.children;
      expect(a.children.single, isNot(same(b.children.single)));
    });

    testComponents('shows an error and loads again with a new source', (tester) async {
      var source = _FakeSource('broken', () async => throw StateError('broken'));
      content = () => [
        SceneModel.from(source, error: (_, error) => SceneNode(name: '$error')),
      ];
      final rebuild = pump(tester);
      await pumpEventQueue();
      expect(_names(root.children.single), ['Bad state: broken']);

      source = _FakeSource('working', () async => Node(name: 'content'));
      await rebuild();
      await pumpEventQueue();
      expect(_names(root.children.single), ['content']);
    });

    testComponents('ignores a model that loads after its source changed', (tester) async {
      final slow = Completer<Node>();
      var source = _FakeSource('slow', () => slow.future);
      content = () => [SceneModel.from(source)];
      final rebuild = pump(tester);

      source = _FakeSource('fast', () async => Node(name: 'fast'));
      await rebuild();
      slow.complete(Node(name: 'slow'));
      await pumpEventQueue();
      expect(_names(root.children.single), ['fast']);
    });
  });
}
