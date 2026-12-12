part of 'theme.dart';

/// A collection of typography styles for content-driven sites.
class ContentTypography {
  const ContentTypography({required this.styles, required this.rules});

  const ContentTypography.none() : styles = const Styles(), rules = const [];

  static final ContentTypography base = _baseContentTypography;

  final Styles styles;
  final List<StyleRule> rules;

  ContentTypography apply({Styles? styles, List<StyleRule>? rules, bool mergeStyles = true, bool mergeRules = true}) {
    return ContentTypography(
      styles: mergeStyles && styles != null ? this.styles.combine(styles) : styles ?? this.styles,
      rules: mergeRules && rules != null ? [...this.rules, ...rules] : rules ?? this.rules,
    );
  }
}

extension on ContentTypography {
  StyleRule build() {
    return css('.content', [
      css('&').styles(color: ContentColors.text).combine(styles),
      ...scopeContent([..._contentStyles, ...rules]),
    ]);
  }
}

@visibleForTesting
List<StyleRule> scopeContent(List<StyleRule> rules) {
  return rules.map(scopeRule).toList();
}

@visibleForTesting
StyleRule scopeRule(StyleRule rule) {
  return switch (rule) {
    NestedStyleRule(:final selector, :final ownStyles, :final children) => NestedStyleRule(
      _scopeSelector(selector),
      ownStyles,
      children.map(scopeRule).toList(),
    ),
    BlockStyleRule(:final selector, :final styles) => BlockStyleRule(
      selector: _scopeSelector(selector),
      styles: styles,
    ),
    // Recurse into at-rules because they don't have a selector of their own
    MediaStyleRule(:final query, :final rules) => MediaStyleRule(
      query: query,
      styles: rules.map(scopeRule).toList(),
    ),
    SupportsStyleRule(:final condition, :final rules) => SupportsStyleRule(
      condition: condition,
      styles: rules.map(scopeRule).toList(),
    ),
    LayerStyleRule(:final name, :final rules) => LayerStyleRule(
      name: name,
      styles: rules.map(scopeRule).toList(),
    ),
    ContainerStyleRule(:final name, :final condition, :final rules) => ContainerStyleRule(
      name: name,
      condition: condition,
      styles: rules.map(scopeRule).toList(),
    ),
    _ => rule,
  };
}

Selector _scopeSelector(Selector selector) {
  if (selector.selector == '&' || selector.selector.isEmpty) {
    return selector;
  }
  return Selector(':where(${selector.selector}):not(:where([class~=not-content],[class~=not-content] *))');
}

final List<StyleRule> _contentStyles = [
  css('a').styles(
    color: ContentColors.links,
    fontWeight: FontWeight.w500,
    textDecoration: TextDecoration(line: TextDecorationLine.underline),
  ),
  css('strong').styles(color: ContentColors.bold, fontWeight: FontWeight.w600),
  css('a strong').styles(color: Color.inherit),
  css('blockquote strong').styles(color: Color.inherit),
  css('thead th strong').styles(color: Color.inherit),
  css('ol').styles(listStyle: ListStyle.decimal),
  css('ol[type="A"]').styles(listStyle: ListStyle.upperAlpha),
  css('ol[type="a"]').styles(listStyle: ListStyle.lowerAlpha),
  css('ol[type="A" s]').styles(listStyle: ListStyle.upperAlpha),
  css('ol[type="a" s]').styles(listStyle: ListStyle.lowerAlpha),
  css('ol[type="I"]').styles(listStyle: ListStyle.upperRoman),
  css('ol[type="i"]').styles(listStyle: ListStyle.lowerRoman),
  css('ol[type="I" s]').styles(listStyle: ListStyle.upperRoman),
  css('ol[type="i" s]').styles(listStyle: ListStyle.lowerRoman),
  css('ol[type="1"]').styles(listStyle: ListStyle.decimal),
  css('ul').styles(listStyle: ListStyle.disc),
  css('ol > li::marker').styles(color: ContentColors.counters, fontWeight: FontWeight.w400),
  css('ul > li::marker').styles(color: ContentColors.bullets),
  css('dt').styles(color: ContentColors.headings, fontWeight: FontWeight.w600),
  css('hr').styles(
    border: Border.all(color: ContentColors.hr),
    raw: {'border-top-width': '1px'},
  ),
  css('blockquote').styles(
    color: ContentColors.quotes,
    fontWeight: FontWeight.w500,
    fontStyle: FontStyle.italic,
    raw: {
      'border-inline-start-width': '0.25rem',
      'border-inline-start-color': ContentColors.quoteBorders.value,
      'quotes': '"\\201C""\\201D""\\2018""\\2019"',
    },
  ),
  css('blockquote p:first-of-type::before').styles(raw: {'content': 'open-quote'}),
  css('blockquote p:last-of-type::after').styles(raw: {'content': 'close-quote'}),
  css('h1').styles(color: ContentColors.headings, fontWeight: FontWeight.w800),
  css('h1 strong').styles(color: Color.inherit, fontWeight: FontWeight.w900),
  css('h2').styles(color: ContentColors.headings, fontWeight: FontWeight.w700),
  css('h2 strong').styles(color: Color.inherit, fontWeight: FontWeight.w800),
  css('h3').styles(color: ContentColors.headings, fontWeight: FontWeight.w600),
  css('h3 strong').styles(color: Color.inherit, fontWeight: FontWeight.w700),
  css('h4').styles(color: ContentColors.headings, fontWeight: FontWeight.w600),
  css('h4 strong').styles(color: Color.inherit, fontWeight: FontWeight.w700),
  css('picture').styles(display: Display.block),
  css('kbd').styles(color: ContentColors.kbd, fontFamily: FontFamily.inherit, fontWeight: FontWeight.w500),
  css('code').styles(color: ContentColors.code, fontWeight: FontWeight.w600),
  css('code::before').styles(content: '`'),
  css('code::after').styles(content: '`'),
  css('a code').styles(color: Color.inherit),
  css('h1 code').styles(color: Color.inherit),
  css('h2 code').styles(color: Color.inherit),
  css('h3 code').styles(color: Color.inherit),
  css('h4 code').styles(color: Color.inherit),
  css('blockquote code').styles(color: Color.inherit),
  css('thead th code').styles(color: Color.inherit),
  css('pre').styles(
    overflow: Overflow.only(x: Overflow.auto),
    color: ContentColors.preCode,
    fontWeight: FontWeight.w400,
    backgroundColor: ContentColors.preBg,
  ),
  css('pre code').styles(
    padding: Padding.zero,
    border: Border.all(width: Unit.zero),
    radius: BorderRadius.circular(Unit.zero),
    color: Color.inherit,
    fontSize: Unit.inherit,
    fontWeight: FontWeight.inherit,
    lineHeight: Unit.inherit,
    backgroundColor: Colors.transparent,
  ),
  css('pre code::before').styles(raw: {'content': 'none'}),
  css('pre code::after').styles(raw: {'content': 'none'}),
  css('table').styles(
    width: Unit.percent(100),
    margin: Margin.symmetric(vertical: 2.em),
    raw: {'table-layout': 'auto'},
  ),
  css('thead').styles(
    border: Border.only(
      bottom: BorderSide(width: 1.px, color: ContentColors.thBorders),
    ),
  ),
  css('thead th').styles(color: ContentColors.headings, fontWeight: FontWeight.w600, raw: {'vertical-align': 'bottom'}),
  css('tbody tr').styles(
    border: Border.only(
      bottom: BorderSide(width: 1.px, color: ContentColors.tdBorders),
    ),
  ),
  css('tbody tr:last-child').styles(
    border: Border.only(bottom: BorderSide(width: Unit.zero)),
  ),
  css('tbody td').styles(raw: {'vertical-align': 'baseline'}),
  css('tfoot').styles(
    border: Border.only(
      top: BorderSide(width: 1.px, color: ContentColors.thBorders),
    ),
  ),
  css('tfoot td').styles(raw: {'vertical-align': 'top'}),
  css('th, td').styles(raw: {'text-align': 'start'}),
  css('figcaption').styles(color: ContentColors.captions),
];
