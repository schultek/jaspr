import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

import '../../components/case_study_card.dart';
import '../../components/gradient_border.dart';
import '../../components/link_button.dart';
import '../../constants/theme.dart';
import '../home/6_showcase/data/showcase_data.dart';
import 'showcase_gallery.dart';

class ShowcasePage extends StatelessComponent {
  const ShowcasePage({super.key});

  @override
  Component build(BuildContext context) {
    final items = ShowcaseItem.fromData(context.page.data['showcase']);
    final rawItems = [
      for (final item in items)
        {
          'title': item.title,
          'url': item.url,
          'displayUrl': item.displayUrl,
          'category': item.category,
          'image': item.image,
        },
    ];

    return div(classes: 'showcase-page', [
      // Header
      div(classes: 'sp-hero', [
        span(classes: 'caption2 text-gradient', [.text('SHOWCASE GALLERY')]),
        h1([
          .text('Built with '),
          span(classes: 'text-gradient', [.text('Jaspr')]),
        ]),
        p(classes: 'sp-subtitle', [
          .text(
            'Explore production websites, documentation hubs, developer tooling, and web apps '
            'built by teams across the Dart and Flutter ecosystem.',
          ),
        ]),
        div(classes: 'sp-header-actions', [
          LinkButton.outlined(
            label: 'Submit Your Project',
            icon: 'external-link',
            to: 'https://github.com/schultek/jaspr/issues/new?template=showcase_submission.yml',
            target: .blank,
          ),
        ]),
      ]),

      // 1. Featured Case Study Card for Flutter & Dart
      div(classes: 'sp-featured-case-study', [
        CaseStudyCard(),
      ]),

      // 2. Filterable Grid of Showcases
      ShowcaseGallery(items: rawItems),

      // Submit Bottom Banner
      div(classes: 'sp-submit-banner', [
        GradientBorder(
          radius: 16,
          fixed: true,
          child: div(classes: 'submit-banner-content', [
            span(classes: 'caption2 text-gradient', [.text('COMMUNITY')]),
            h3([.text('Built something with Jaspr?')]),
            p([
              .text(
                'We’d love to feature your website or web app in the official showcase. '
                'Open an issue using our GitHub submission template to share your work.',
              ),
            ]),
            div(classes: 'banner-actions', [
              LinkButton.filled(
                label: 'Submit Your Website',
                icon: 'external-link',
                to: 'https://github.com/schultek/jaspr/issues/new?template=showcase_submission.yml',
                target: .blank,
              ),
            ]),
          ]),
        ),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.showcase-page', [
      css('&').styles(
        position: .relative(),
        display: .flex,
        flexDirection: .column,
        alignItems: .center,
        padding: .only(top: 8.5.rem, bottom: 6.rem),
        boxSizing: .borderBox,
      ),
      css('&::before').styles(
        content: '',
        position: .absolute(top: (-8).rem, left: 50.percent),
        zIndex: .new(-1),
        width: 70.vw,
        height: 40.rem,
        transform: .translate(x: (-50).percent),
        radius: .circular(100.percent),
        opacity: 0.06,
        pointerEvents: .none,
        raw: {'filter': 'blur(72px)', '-webkit-filter': 'blur(72px)', 'background': primaryGradient},
      ),
      css('.sp-hero', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          alignItems: .center,
          textAlign: .center,
          maxWidth: 50.rem,
          padding: .symmetric(horizontal: contentPadding),
          margin: .only(bottom: 3.5.rem),
          boxSizing: .borderBox,
        ),
        css('h1').styles(
          fontSize: 3.2.rem,
          fontWeight: .w800,
          margin: .only(top: 0.4.rem, bottom: 1.rem),
          raw: {'text-wrap': 'balance'},
        ),
        css('.sp-subtitle').styles(
          fontSize: 1.2.rem,
          color: textDark,
          lineHeight: 1.6.em,
          margin: .only(bottom: 2.rem),
          raw: {'text-wrap': 'balance'},
        ),
        css('.sp-header-actions').styles(
          display: .flex,
          justifyContent: .center,
        ),
      ]),
      css('.sp-featured-case-study', [
        css('&').styles(
          width: 100.percent,
          maxWidth: maxContentWidth,
          padding: .symmetric(horizontal: contentPadding),
          margin: .only(bottom: 5.rem),
          boxSizing: .borderBox,
        ),
      ]),
      css('.sp-submit-banner', [
        css('&').styles(
          width: 100.percent,
          maxWidth: 46.rem,
          padding: .symmetric(horizontal: contentPadding),
          boxSizing: .borderBox,
        ),
        css('.submit-banner-content').styles(
          display: .flex,
          flexDirection: .column,
          padding: .all(2.8.rem),
          backgroundColor: surface,
          radius: .circular(16.px),
          textAlign: .center,
          alignItems: .center,
        ),
        css('h3').styles(
          fontSize: 1.85.rem,
          fontWeight: .w700,
          margin: .only(top: 0.4.rem, bottom: 0.6.rem),
        ),
        css('p').styles(
          maxWidth: 36.rem,
          fontSize: 1.05.rem,
          color: textDark,
          lineHeight: 1.6.em,
          margin: .only(bottom: 1.8.rem),
          raw: {'text-wrap': 'balance'},
        ),
      ]),
    ]),
    css.media(.screen(maxWidth: 850.px), [
      css('.showcase-page .featured-body').styles(flexDirection: .column),
      css('.showcase-page .sp-hero h1').styles(fontSize: 2.3.rem),
    ]),
    css.media(.screen(maxWidth: 820.px), [
      css('.showcase-page .sp-featured-case-study').styles(padding: .zero),
      css('.showcase-page .sp-submit-banner').styles(
        maxWidth: 100.percent,
        padding: .zero,
      ),
      css('.showcase-page .sp-submit-banner .gradient-border').styles(display: .none),
      css('.showcase-page .sp-submit-banner .submit-banner-content').styles(
        padding: .symmetric(horizontal: 1.75.rem, vertical: 2.25.rem),
        radius: .circular(.zero),
        border: .all(color: borderColor, width: 1.px),
        raw: {'border-left': '0', 'border-right': '0'},
      ),
    ]),
  ];
}
