import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_router/jaspr_router.dart';

import '../constants/theme.dart';

class Header extends StatelessComponent {
  const Header({super.key});

  @override
  Component build(BuildContext context) {
    // {{#multipage}}`context.url` reads the current route path during server-side / static rendering.{{/multipage}}{{^multipage}}`RouteState.of(context).location` tracks the active path during client-side routing.{{/multipage}}
    final activePath = {{^multipage}}RouteState.of(context).location{{/multipage}}{{#multipage}}context.url{{/multipage}};

    return header([
      nav(attributes: const {'aria-label': 'Main navigation'}, [
        for (final route in const [
          (label: 'Home', path: '/'),
          (label: 'About', path: '/about'),
        ])
          // `Link` from `jaspr_router` renders an `<a>` tag with route preloading and navigation support.
          Link(
            to: route.path,
            classes: activePath == route.path ? 'active' : null,
            attributes: activePath == route.path ? const {'aria-current': 'page'} : null,
            child: .text(route.label),
          ),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('header', [
      css('&').styles(
        display: .flex,
        padding: .only(top: 1.5.rem, left: 1.5.rem, right: 1.5.rem),
        justifyContent: .center,
      ),
      css('nav', [
        css('&').styles(
          display: .inlineFlex,
          padding: .all(0.3.rem),
          border: .all(color: borderColor, width: 2.px),
          radius: .circular(12.px),
          shadow: BoxShadow(
            offsetX: 2.px,
            offsetY: 2.px,
            blur: 12.px,
            color: shadowColor,
          ),
          alignItems: .center,
          gap: .all(0.25.rem),
          backgroundColor: backgroundColor,
        ),
        css('a', [
          css('&').styles(
            display: .flex,
            padding: .symmetric(vertical: 0.45.rem, horizontal: 1.15.rem),
            radius: .circular(8.px),
            transition: Transition.combine([
              Transition('color', duration: 150.ms, curve: .ease),
              Transition('background-color', duration: 150.ms, curve: .ease),
            ]),
            alignItems: .center,
            color: textDark,
            fontSize: 0.9.rem,
            fontWeight: .w500,
          ),
          css('&:hover').styles(
            color: primaryColor,
            backgroundColor: surfaceLow,
          ),
          css('&.active', [
            css('&').styles(
              color: primaryColor,
              fontWeight: .w600,
              backgroundColor: primaryFaded,
            ),
            css('&:hover').styles(
              color: primaryColor,
              backgroundColor: primaryFaded,
            ),
          ]),
        ]),
      ]),
    ]),
  ];
}
