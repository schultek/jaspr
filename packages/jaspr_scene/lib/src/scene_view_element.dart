import 'package:jaspr/dom.dart' show Position, Styles, div;
import 'package:jaspr/jaspr.dart';

/// The HTML of a `SceneView`, which has to be the same on the server and the client.
class SceneViewElement extends StatelessComponent {
  const SceneViewElement({
    this.canvasKey,
    this.label,
    this.id,
    this.classes,
    this.styles,
    this.attributes,
    required this.children,
    super.key,
  });

  final Key? canvasKey;
  final String? label;
  final String? id;
  final String? classes;
  final Styles? styles;
  final Map<String, String>? attributes;

  /// The content next to the canvas.
  final List<Component> children;

  @override
  Component build(BuildContext context) {
    return div(
      id: id,
      classes: classes,
      styles: Styles.combine([
        const Styles(position: Position.relative()),
        ?styles,
      ]),
      attributes: attributes,
      [
        Component.element(
          key: canvasKey,
          tag: 'canvas',
          styles: const Styles(raw: {'display': 'block', 'width': '100%', 'height': '100%'}),
          attributes: {
            if (label case final label?) ...{'role': 'img', 'aria-label': label},
          },
        ),
        ...children,
      ],
    );
  }
}
