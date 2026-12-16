import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

// A lightweight inline SVG icon component.
//
// Using `currentColor` for the stroke lets icons inherit the text color of their parent element.
class Icon extends StatelessComponent {
  const Icon(this.pathData, {this.size = 18, super.key});

  static const minus = 'M5 12h14';
  static const plus = 'M12 5v14M5 12h14';

  final String pathData;
  final int size;

  @override
  Component build(BuildContext context) {
    return svg(
      viewBox: '0 0 24 24',
      width: size.px,
      height: size.px,
      attributes: const {
        'fill': 'none',
        'stroke': 'currentColor',
        'stroke-width': '2',
        'stroke-linecap': 'round',
        'stroke-linejoin': 'round',
        'aria-hidden': 'true',
      },
      [
        path(d: pathData, []),
      ],
    );
  }
}
