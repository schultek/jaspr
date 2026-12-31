import 'package:jaspr/dom.dart' show Styles, div;
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;
import 'package:vector_math/vector_math.dart' show Matrix4, Vector3;

import 'scene_nodes.dart';
import 'scene_view.dart';

/// Places HTML over the canvas at a point in the scene, such as a label or a tooltip.
///
/// The point is relative to the closest scene component above, so an anchor
/// in the children of a `SceneNode` follows that node.
/// The center of [child] is at the point.
///
/// The HTML is always in front of the scene, even if the point is behind an object.
/// It is hidden while the point is behind the camera.
class SceneAnchor extends StatefulComponent {
  /// Creates an anchor that shows [child] at [position].
  const SceneAnchor({this.position, this.classes, required this.child, super.key});

  /// The position relative to the parent node. Defaults to its origin.
  final Vector3? position;

  /// The CSS classes of the element that contains [child].
  final String? classes;

  /// The content to show.
  final Component child;

  @override
  State<SceneAnchor> createState() => _SceneAnchorState();
}

class _SceneAnchorState extends State<SceneAnchor> {
  final GlobalNodeKey<web.HTMLElement> _key = GlobalNodeKey();
  Listenable? _frame;
  SceneScope? _scope;
  late Matrix4 Function() _parentTransform;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final parent = resolveSceneParent(context);
    _parentTransform = () => parent.globalTransform;
    _scope = SceneScope.maybeOf(context);
    final frame = _scope?.frame;
    if (!identical(frame, _frame)) {
      _frame?.removeListener(_updatePosition);
      _frame = frame?..addListener(_updatePosition);
    }
  }

  // Moves the element directly, since a rebuild for each frame would be slow.
  void _updatePosition() {
    final element = _key.currentNode;
    if (element == null) return;
    final point = _parentTransform().transformed3(component.position ?? Vector3.zero());
    final position = _scope?.view?.project(point);
    if (position == null) {
      element.style.visibility = 'hidden';
      return;
    }
    element.style
      ..transform = 'translate(-50%, -50%) translate(${position.x}px, ${position.y}px)'
      ..visibility = 'visible';
  }

  @override
  void dispose() {
    _frame?.removeListener(_updatePosition);
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    return div(
      key: _key,
      classes: component.classes,
      // Hidden until the first frame, when the position is known.
      styles: const Styles(raw: {'position': 'absolute', 'top': '0', 'left': '0', 'visibility': 'hidden'}),
      [component.child],
    );
  }
}
