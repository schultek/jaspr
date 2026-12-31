import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../constants/theme.dart';
import '../home/6_showcase/components/showcase_card.dart';
import '../home/6_showcase/data/showcase_data.dart';

@client
class ShowcaseGallery extends StatefulComponent {
  const ShowcaseGallery({required this.items, super.key});

  final List<Map<String, String>> items;

  @override
  State<ShowcaseGallery> createState() => _ShowcaseGalleryState();

  @css
  static List<StyleRule> get styles => [
    css('.sp-grid-section', [
      css('&').styles(
        width: 100.percent,
        maxWidth: maxContentWidth,
        padding: .symmetric(horizontal: contentPadding),
        margin: .only(bottom: 5.rem),
        boxSizing: .borderBox,
      ),
      css('.sp-grid-header').styles(
        display: .flex,
        flexDirection: .column,
        gap: .row(1.25.rem),
        margin: .only(bottom: 2.25.rem),
      ),
      css('.sp-grid-header h3').styles(
        fontSize: 1.85.rem,
        fontWeight: .w700,
        margin: .only(top: .zero, bottom: 0.35.rem),
      ),
      css('.sp-grid-header p').styles(
        fontSize: 1.rem,
        color: textDim,
        margin: .zero,
      ),
      css('.sp-filter-row').styles(
        display: .flex,
        flexWrap: .wrap,
        gap: .all(0.5.rem),
      ),
      css('.sp-filter-chip', [
        css('&').styles(
          padding: .symmetric(horizontal: 0.9.rem, vertical: 0.45.rem),
          radius: .circular(20.px),
          border: .all(color: borderColor2, width: 1.px),
          backgroundColor: surfaceLow,
          color: textDark,
          fontSize: 0.85.rem,
          fontWeight: .w600,
          cursor: .pointer,
          transition: Transition.combine([
            Transition('background-color', duration: 150.ms),
            Transition('border-color', duration: 150.ms),
            Transition('color', duration: 150.ms),
          ]),
        ),
        css('&:hover').styles(
          border: .all(color: primaryMid, width: 1.px),
          color: textBlack,
        ),
        css('&.active').styles(
          backgroundColor: primaryMid,
          border: .all(color: primaryMid, width: 1.px),
          color: Colors.white,
        ),
        css('&:focus-visible').styles(
          outline: .new(color: primaryMid, style: .solid, width: OutlineWidth(2.px), offset: 2.px),
        ),
      ]),
      css('.sp-grid', [
        css('&').styles(
          display: .grid,
          gap: .all(1.8.rem),
          raw: {'grid-template-columns': 'repeat(auto-fill, minmax(300px, 1fr))'},
        ),
      ]),
    ]),
  ];
}

class _ShowcaseGalleryState extends State<ShowcaseGallery> {
  String _selectedCategory = 'All';

  @override
  Component build(BuildContext context) {
    final parsed = [for (final item in component.items) ShowcaseItem.fromMap(item)];
    final categories = {'All', for (final item in parsed) item.category}.toList();
    final filtered = _selectedCategory == 'All'
        ? parsed
        : parsed.where((item) => item.category == _selectedCategory).toList();

    return div(classes: 'sp-grid-section', [
      div(classes: 'sp-grid-header', [
        div(classes: 'sp-grid-title-row', [
          div([
            h3([.text('Community & Production Projects')]),
            if (filtered.length == parsed.length)
              p([.text('Explore featured projects built with Jaspr.')])
            else
              p([.text('Showing ${filtered.length} of ${parsed.length} featured projects built with Jaspr.')]),
          ]),
        ]),
        div(classes: 'sp-filter-row', [
          for (final category in categories)
            button(
              type: .button,
              classes: 'sp-filter-chip${_selectedCategory == category ? ' active' : ''}',
              attributes: {'aria-pressed': '${_selectedCategory == category}'},
              onClick: () {
                setState(() {
                  _selectedCategory = category;
                });
              },
              [.text(category)],
            ),
        ]),
      ]),
      div(classes: 'sp-grid', [
        for (final item in filtered) ShowcaseCard(item: item, compact: false),
      ]),
    ]);
  }
}
