import 'rules.dart';
import 'selector.dart';
import 'styles.dart';

/// Styling utility to create nested style definitions.
///
/// ### 1. **Annotation**
/// Use as `@css` annotation to create a global styles definition:
///
/// ```dart
/// @css
/// final styles = [
///   css('.someclass').styles(width: 100.px)
/// ];
/// ```
///
/// Only allowed on global variables, global getters, static fields and static getters.
/// Must be of type `List<StyleRule>`.
///
/// ### 2. **Styling**
/// Use as `css()` method to define style rules:
///
/// - Provide any valid css selector and chain a set of styles:
///   ```dart
///   css('.someclass').styles(
///     width: 100.px,
///     color: Colors.black,
///   )
///   ```
///
/// - Provide a second parameter to define nested rules. Use '&' to refer to the parent selector.
///   ```dart
///   css('.someclass', [
///     css('&').styles(width: 100.px),
///     css('&:hover').styles(backgroundColor: Colors.blue),
///   ])
///   ```
///
///   Nested rules are rendered as [nested css](https://developer.mozilla.org/en-US/docs/Web/CSS/CSS_nesting),
///   which is what the definition already looks like:
///
///   ```css
///   .someclass {
///     width: 100px;
///     &:hover {
///       background-color: blue;
///     }
///   }
///   ```
///
/// - Use special rule variants:
///   ```dart
///   css.import('/some/external/styles.css');
///   css.fontFace(fontFamily: 'SomeFont', url: '/some/font.ttf');
///   css.media(MediaQuery.screen(minWidth: 800.px), [
///     css('.someclass').styles(width: 200.px),
///   ]);
///   css.container('(min-width: 400px)', [
///     css('.someclass').styles(width: 200.px),
///   ]);
///   ```
const css = CssUtility._();

class CssUtility {
  const CssUtility._();

  /// Renders a css rule with the given selector.
  ///
  /// Use chained calls to [Styles] groups to define the styles for the rule.
  ///
  /// Rules can be nested using the optional second list parameter. Nested rules
  /// can use the `&` symbol in their selector to refer to the parent selector.
  NestedStyleRule call(String selector, [List<StyleRule> children = const []]) {
    return NestedStyleRule(Selector(selector), Styles(), children);
  }

  /// Renders a `@import url(...)` css rule.
  ///
  /// The `@import` CSS at-rule is used to import style rules from other valid stylesheets.
  ImportStyleRule import(String url) {
    return ImportStyleRule(url);
  }

  /// Renders a `@font-face` css rule.
  ///
  /// The `@font-face` CSS at-rule specifies a custom font with which to display text; the font can be loaded from
  /// either a remote server or a locally-installed font on the user's own computer.
  FontFaceStyleRule fontFace({required String family, FontStyle? style, required String url}) {
    return FontFaceStyleRule(family: family, style: style, url: url);
  }

  /// Renders a `@media` css rule.
  ///
  /// The `@media` CSS at-rule can be used to apply part of a style sheet based on the result of one or more media
  /// queries. With it, you specify a media query and a block of CSS to apply to the document if and only if the media
  /// query matches the device on which the content is being used.
  MediaStyleRule media(MediaQuery query, List<StyleRule> styles) {
    return MediaStyleRule(query: query, styles: styles);
  }

  /// Renders a `@layer` css rule.
  ///
  /// The `@layer` CSS at-rule is used to declare a cascade layer and can also be used to define the order of
  /// precedence in case of multiple cascade layers.
  LayerStyleRule layer(List<StyleRule> styles, {String? name}) {
    return LayerStyleRule(name: name, styles: styles);
  }

  /// Renders a `@supports` css rule.
  ///
  /// The `@supports` CSS at-rule lets you specify CSS declarations that depend on a browser's support for CSS
  /// features. Using this at-rule is commonly called a feature query. The rule must be placed at the top level of
  /// your code or nested inside any other conditional group at-rule.
  SupportsStyleRule supports(String condition, List<StyleRule> styles) {
    return SupportsStyleRule(condition: condition, styles: styles);
  }

  /// Renders a `@container` css rule.
  ///
  /// The `@container` CSS at-rule is used to apply styles to elements based on the size or other features of their
  /// container instead of the viewport. The [query] is rendered as written: a condition such as `(min-width: 400px)`,
  /// a container name (see `containerName`), or a name followed by a condition, and several of these separated by
  /// commas. It is checked against the nearest ancestor with a matching [ContainerType] and, if the query names one,
  /// that container name.
  ///
  /// ```dart
  /// css('.sidebar').styles(containerType: ContainerType.inlineSize),
  /// css.container('(max-width: 400px)', [
  ///   css('.card').styles(flexDirection: FlexDirection.column),
  /// ]),
  /// ```
  ContainerStyleRule container(String query, List<StyleRule> styles) {
    return ContainerStyleRule(query: query, styles: styles);
  }

  /// Renders a `@keyframes` css rule.
  ///
  /// The `@keyframes` CSS at-rule controls the intermediate steps in a CSS animation sequence by defining styles for
  /// keyframes (or waypoints) along the animation sequence. This gives more control over the intermediate steps of
  /// the animation sequence than transitions.
  KeyframesStyleRule keyframes(String name, Map<String, Styles> styles) {
    return KeyframesStyleRule(name: name, styles: styles);
  }
}
