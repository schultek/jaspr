import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../constants/theme.dart';{{#flutter}}
import 'embedded_counter.dart';{{/flutter}}
import 'icon.dart';

// A stateful component demonstrating interactive client-side updates via `setState`.
class Counter extends StatefulComponent {
  const Counter({super.key});

  @override
  State<Counter> createState() => CounterState();
}

class CounterState extends State<Counter> {
  int count = 0;

  @override
  Component build(BuildContext context) {
    {{#flutter}}final counter = {{/flutter}}{{^flutter}}return {{/flutter}}div(classes: 'counter', [
      button(
        type: .button,
        attributes: const {'aria-label': 'Decrement count'},
        onClick: () {
          setState(() => count--);
        },
        [const Icon(Icon.minus)],
      ),
      span([.text('$count')]),
      button(
        type: .button,
        attributes: const {'aria-label': 'Increment count'},
        onClick: () {
          setState(() => count++);
        },
        [const Icon(Icon.plus)],
      ),
    ]);{{#flutter}}

    return div(classes: 'counter-group', [
      counter,
      EmbeddedCounter(
        count: count,
        onChange: (value) {
          setState(() => count = value);
        },
      ),
    ]);{{/flutter}}
  }

  @css
  static List<StyleRule> get styles => [{{#flutter}}
    css('.counter-group').styles(
      display: .flex,
      flexDirection: .column,
      alignItems: .center,
    ),{{/flutter}}
    css('.counter', [
      css('&')
          .styles(
            display: .inlineFlex,
            padding: .all(0.35.rem),
            border: .all(color: borderColor, width: 2.px),
            radius: .circular(12.px),
            shadow: cardShadow,
            alignItems: .center,
            gap: .all(0.25.rem),
          )
          .combine(cardBackground),
      css('button', [
        css('&').styles(
          display: .flex,
          width: 2.75.rem,
          height: 2.75.rem,
          padding: .zero,
          border: .none,
          radius: .circular(8.px),
          cursor: .pointer,
          transition: Transition.combine([
            Transition('background-color', duration: 150.ms, curve: .ease),
            Transition('color', duration: 150.ms, curve: .ease),
            Transition('transform', duration: 100.ms, curve: .ease),
          ]),
          justifyContent: .center,
          alignItems: .center,
          color: textBlack,
          backgroundColor: Colors.transparent,
        ),
        css('&:hover').styles(
          color: primaryColor,
          backgroundColor: surfaceColor,
        ),
        css('&:active').styles(
          transform: .scale(0.92),
        ),
      ]),
      css('span').styles(
        minWidth: 3.5.rem,
        padding: .symmetric(horizontal: 0.75.rem),
        userSelect: .none,
        color: primaryColor,
        textAlign: .center,
        fontSize: 1.375.rem,
        fontWeight: .w700,
        // `tabular-nums` keeps digits fixed-width so the counter never shifts horizontally.
        raw: {'font-variant-numeric': 'tabular-nums'},
      ),
    ]),
  ];
}
