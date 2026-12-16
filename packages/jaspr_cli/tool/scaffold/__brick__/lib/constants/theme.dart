import 'package:jaspr/dom.dart';

// As your CSS styles are defined using just Dart, you can simply
// use global variables or constants for common values like colors and shadows.
const primaryColor = Color('#0066B4');
const primaryHoverColor = Color('#004377');
const primaryFaded = Color('#0066B414');

const textBlack = Color('#222222');
const textDark = Color('#555555');

const backgroundColor = Color('#FFFFFF');
const surfaceColor = Color('#F5F5F5');
const surfaceLow = Color('#F8F8F8');

const borderColor = Color('#EEEEEE');
const borderHoverColor = Color('#CCCCCC');
const shadowColor = Color('#0001');

final cardShadow = BoxShadow(
  offsetX: 4.px,
  offsetY: 4.px,
  blur: 20.px,
  color: shadowColor,
);

final cardBackground = {
  'background-image': 'linear-gradient(180deg, ${backgroundColor.value} 0%, ${surfaceLow.value} 100%)',
};

// Defines the global CSS styles for this project.
//
// Top-level `@css` getters are automatically compiled into `main.css` by Jaspr
// across all rendering modes (static, server, and client).
@css
List<StyleRule> get styles => [
  // Each style rule takes a valid CSS selector and a set of styles.
  // Styles are defined using type-safe CSS bindings and can be freely chained and nested.
  css('*, *::before, *::after').styles(
    boxSizing: .borderBox,
  ),
  css('html, body').styles(
    width: 100.percent,
    minHeight: 100.vh,
    padding: .zero,
    margin: .zero,
    color: textDark,
    fontFamily: const .list([
      FontFamilies.uiSansSerif,
      FontFamilies.systemUi,
      FontFamilies.sansSerif,
    ]),
    backgroundColor: backgroundColor,
    raw: {
      // Progressive enhancement over `100.vh` for mobile browsers with dynamic toolbars.
      'min-height': '100dvh',
      '-webkit-font-smoothing': 'antialiased',
      '-moz-osx-font-smoothing': 'grayscale',
    },
  ),
  css('h1').styles(
    margin: .zero,
    color: textBlack,
    fontSize: 3.5.rem,
    fontWeight: .w800,
    letterSpacing: (-0.03).em,
    lineHeight: 1.1.em,
    // Use `raw` for modern CSS properties that are not yet typed on `Styles`.
    raw: {'text-wrap': 'balance'},
  ),
  css('p').styles(
    margin: .zero,
    color: textDark,
    lineHeight: 1.6.em,
    raw: {'text-wrap': 'pretty'},
  ),
  css('a', [
    // In native CSS nesting, '&' refers to the parent selector ('a').
    css('&').styles(
      transition: Transition('color', duration: 150.ms, curve: .ease),
      color: primaryColor,
      textDecoration: .none,
    ),
    css('&:hover').styles(
      color: primaryHoverColor,
    ),
    css('&:focus-visible').styles(
      outline: Outline(
        color: primaryColor,
        style: .solid,
        width: OutlineWidth(2.px),
        offset: 2.px,
      ),
    ),
  ]),
  css('button:focus-visible').styles(
    outline: Outline(
      color: primaryColor,
      style: .solid,
      width: OutlineWidth(2.px),
      offset: 2.px,
    ),
  ),
  // Responsive media queries scale typography cleanly on smaller viewports.
  css.media(.all(maxWidth: 640.px), [
    css('h1').styles(fontSize: 2.6.rem),
  ]),
  // Respect user motion preferences for accessibility.
  css.media(.raw('(prefers-reduced-motion: reduce)'), [
    css('*').styles(
      raw: {
        'transition-duration': '0.01ms !important',
        'animation-duration': '0.01ms !important',
      },
    ),
  ]),
];
