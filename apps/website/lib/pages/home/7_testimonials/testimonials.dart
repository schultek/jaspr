import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

import '../../../constants/theme.dart';
import 'components/testimonial_card.dart';

class Testimonials extends StatelessComponent {
  const Testimonials({super.key});

  @override
  Component build(BuildContext context) {
    final rawTestimonials = context.page.data['testimonials'];
    final items = rawTestimonials is List
        ? [
            for (final entry in rawTestimonials)
              if (entry is Map) entry.cast<String, Object?>(),
          ]
        : const <Map<String, Object?>>[];

    return section(id: 'testimonials', [
      h2([.text('Trusted by '), br(), .text('the Community')]),
      div(classes: 'testimonials-grid', [
        for (final item in items)
          TestimonialCard(
            quote: item['quote']?.toString() ?? '',
            name: item['name']?.toString() ?? '',
            position: item['position']?.toString() ?? '',
            picture: item['picture']?.toString() ?? '',
            link: item['link']?.toString() ?? '',
          ),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('#testimonials', [
      css('&').styles(
        display: .flex,
        padding: .only(top: sectionPadding),
        flexDirection: .column,
        alignItems: .center,
        textAlign: .center,
      ),
      css('.testimonials-grid', [
        css('&').styles(
          maxWidth: maxContentWidth,
          padding: .symmetric(horizontal: contentPadding),
          margin: .only(top: 3.rem, bottom: 4.rem),
          gap: .all(1.5.rem),
          raw: {'column-count': '3'},
        ),
        css('& > *').styles(raw: {'break-inside': 'avoid'}),
      ]),
    ]),
    css.media(.screen(maxWidth: 1200.px), [
      css('#testimonials .testimonials-grid', [
        css('&').styles(raw: {'column-count': '2'}),
      ]),
    ]),
    css.media(.screen(maxWidth: 750.px), [
      css('#testimonials .testimonials-grid', [
        css('&').styles(raw: {'column-count': '1'}),
      ]),
    ]),
  ];
}
