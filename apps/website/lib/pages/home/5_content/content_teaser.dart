import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../../components/icon.dart';
import '../../../components/link_button.dart';
import '../../../constants/theme.dart';

class ContentTeaser extends StatelessComponent {
  const ContentTeaser({super.key});

  @override
  Component build(BuildContext context) {
    return section(id: 'content-teaser', [
      div(classes: 'content-teaser-container', [
        div(classes: 'content-featured-card', [
          a(
            href: '/jaspr-content',
            classes: 'content-cover-link',
            attributes: {'tabindex': '-1', 'aria-hidden': 'true'},
            [],
          ),
          div(classes: 'content-card-top', [
            div(classes: 'content-logo-preview', [
              img(
                src: 'images/jaspr_content_logo.svg',
                alt: 'Jaspr Content Logo',
                classes: 'content-logo-img',
              ),
            ]),
            div(classes: 'content-card-text', [
              div(classes: 'content-badge', [
                span(classes: 'caption2 text-gradient', [.text('STATIC SITES & DOCUMENTATION')]),
              ]),
              h2([.text('Build content-driven sites with Jaspr Content')]),
              p(classes: 'content-card-desc', [
                .text(
                  'Turn standard Markdown, YAML frontmatter, and interactive Dart components into fast, SEO-ready '
                  'documentation sites, blogs, and content portals—with typed layouts, custom themes, and zero '
                  'unnecessary JavaScript.',
                ),
              ]),
            ]),
          ]),
          div(classes: 'content-feature-tags', [
            span(classes: 'content-feature-tag', [
              span(classes: 'feature-tag-icon', [Icon('file-text', size: 0.9.rem)]),
              span([.text('Markdown + Frontmatter')]),
            ]),
            span(classes: 'content-feature-tag', [
              span(classes: 'feature-tag-icon', [Icon('code', size: 0.9.rem)]),
              span([.text('Embedded Dart Components')]),
            ]),
            span(classes: 'content-feature-tag', [
              span(classes: 'feature-tag-icon', [Icon('zap', size: 0.9.rem)]),
              span([.text('Zero-JS Static HTML')]),
            ]),
          ]),
          div(classes: 'content-card-action', [
            LinkButton.filled(
              label: 'Explore Jaspr Content',
              icon: 'arrow-right',
              to: '/jaspr-content',
            ),
            LinkButton.outlined(
              label: 'Read Docs',
              icon: 'book-open',
              to: 'https://docs.jaspr.site/content',
              target: .blank,
            ),
          ]),
        ]),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('#content-teaser', [
      css('&').styles(
        display: .flex,
        padding: .only(bottom: sectionPadding),
        justifyContent: .center,
        alignItems: .center,
        boxSizing: .borderBox,
      ),
      css('.content-teaser-container').styles(
        width: 100.percent,
        maxWidth: maxContentWidth,
        padding: .symmetric(horizontal: contentPadding),
        boxSizing: .borderBox,
      ),
      css('.content-featured-card', [
        css('&').styles(
          position: .relative(),
          padding: .all(2.5.rem),
          backgroundColor: surface,
          radius: .circular(16.px),
          border: .all(color: borderColor, width: 1.px),
          display: .flex,
          flexDirection: .column,
          boxSizing: .borderBox,
          width: 100.percent,
          cursor: .pointer,
          transition: Transition('border-color', duration: Duration(milliseconds: 250)),
        ),
        css('.content-cover-link').styles(
          position: .absolute(top: .zero, right: .zero, bottom: .zero, left: .zero),
          zIndex: .new(10),
          radius: .circular(16.px),
        ),
        css('&:hover', [
          css('&').styles(
            border: .all(color: borderColor2, width: 1.px),
          ),
          css('.content-logo-img').styles(
            raw: {
              'transform': 'translateY(-6px) rotate(1.5deg) scale(1.03)',
              'filter': 'drop-shadow(0 20px 32px rgba(0, 102, 180, 0.28))',
            },
          ),
        ]),
      ]),
      css('.content-card-top', [
        css('&').styles(
          display: .flex,
          flexDirection: .row,
          justifyContent: .spaceBetween,
          alignItems: .center,
          gap: .column(3.rem),
          margin: .only(bottom: 1.75.rem),
        ),
      ]),
      css('.content-card-text', [
        css('&').styles(
          order: 1,
          display: .flex,
          flexDirection: .column,
          alignItems: .start,
          textAlign: .start,
          flex: .new(grow: 1, shrink: 1, basis: 28.rem),
        ),
        css('h2').styles(
          margin: .only(top: .zero, bottom: 0.8.rem),
          raw: {'text-wrap': 'balance'},
        ),
      ]),
      css('.content-badge').styles(
        display: .flex,
        alignItems: .center,
        gap: .column(0.8.rem),
        margin: .only(bottom: 1.rem),
      ),
      css('.content-card-desc').styles(
        maxWidth: 46.rem,
        margin: .zero,
        color: textDark,
        fontSize: 1.05.rem,
        lineHeight: 1.6.em,
        raw: {'text-wrap': 'balance'},
      ),
      css('.content-logo-preview', [
        css('&').styles(
          order: 2,
          display: .flex,
          alignItems: .center,
          justifyContent: .center,
          flex: .new(grow: 0, shrink: 0, basis: 15.rem),
          padding: .symmetric(vertical: 1.rem, horizontal: 1.25.rem),
          radius: .circular(16.px),
          raw: {
            'background':
                'radial-gradient(circle, rgba(0, 102, 180, 0.12) 0%, rgba(9, 56, 126, 0.04) 50%, transparent 72%)',
          },
        ),
      ]),
      css('.content-logo-img').styles(
        width: 100.percent,
        maxWidth: 13.5.rem,
        height: .auto,
        display: .block,
        raw: {
          'filter': 'drop-shadow(0 12px 24px rgba(0, 0, 0, 0.15))',
          'transition': 'transform 320ms cubic-bezier(0.16, 1, 0.3, 1), filter 320ms ease',
        },
      ),
      css('.content-feature-tags', [
        css('&').styles(
          display: .flex,
          flexWrap: .wrap,
          gap: .all(0.5.rem),
          margin: .only(bottom: 1.75.rem),
        ),
        css('.content-feature-tag').styles(
          display: .inlineFlex,
          alignItems: .center,
          gap: .column(0.4.rem),
          padding: .symmetric(horizontal: 0.72.rem, vertical: 0.4.rem),
          radius: .circular(8.px),
          backgroundColor: surfaceLow,
          border: .all(color: borderColor, width: 1.px),
          fontSize: 0.8.rem,
          fontWeight: .w500,
          color: textBlack,
          whiteSpace: .noWrap,
        ),
        css('.feature-tag-icon').styles(
          display: .inlineFlex,
          alignItems: .center,
          justifyContent: .center,
          color: primaryMid,
        ),
      ]),
      css('.content-card-action', [
        css('&').styles(
          position: .relative(),
          zIndex: .new(11),
          display: .flex,
          flexWrap: .wrap,
          gap: .all(0.85.rem),
          justifyContent: .start,
          alignItems: .center,
          raw: {'pointer-events': 'none'},
        ),
        css('& > *').styles(raw: {'pointer-events': 'auto'}),
      ]),
    ]),
    css.media(.screen(maxWidth: 1050.px), [
      css('#content-teaser .content-card-top').styles(
        gap: .column(1.75.rem),
      ),
      css('#content-teaser .content-card-text').styles(
        flex: .new(grow: 1, shrink: 1, basis: 22.rem),
      ),
      css('#content-teaser .content-logo-preview').styles(
        flex: .new(grow: 0, shrink: 0, basis: 10.5.rem),
        padding: .symmetric(vertical: 0.75.rem, horizontal: 0.85.rem),
      ),
      css('#content-teaser .content-logo-img').styles(
        maxWidth: 9.rem,
      ),
    ]),
    css.media(.screen(maxWidth: 820.px), [
      css('#content-teaser .content-teaser-container').styles(padding: .zero),
      css('#content-teaser .content-featured-card').styles(
        padding: .symmetric(horizontal: 1.75.rem, vertical: 2.25.rem),
        radius: .circular(.zero),
        raw: {'border-left': '0', 'border-right': '0'},
      ),
      css('#content-teaser .content-cover-link').styles(radius: .circular(.zero)),
      css('#content-teaser .content-card-top').styles(
        display: .block,
        margin: .only(bottom: 1.25.rem),
        raw: {'display': 'flow-root'},
      ),
      css('#content-teaser .content-card-text').styles(
        display: .block,
        width: 100.percent,
        textAlign: .start,
      ),
      css('#content-teaser .content-card-text h2').styles(
        raw: {'text-wrap': 'wrap'},
      ),
      css('#content-teaser .content-badge').styles(
        display: .block,
        margin: .only(bottom: 0.65.rem),
      ),
      css('#content-teaser .content-badge .caption2').styles(
        fontSize: 0.72.rem,
      ),
      css('#content-teaser .content-card-desc').styles(
        fontSize: 1.rem,
        textAlign: .start,
        raw: {'text-wrap': 'wrap'},
      ),
      css('#content-teaser .content-feature-tags').styles(justifyContent: .start),
      css('#content-teaser .content-card-action').styles(justifyContent: .start),
      css('#content-teaser .content-logo-preview').styles(
        display: .block,
        width: .auto,
        padding: .all(0.45.rem),
        margin: .only(left: 1.rem, bottom: 0.5.rem),
        raw: {'float': 'right'},
      ),
      css('#content-teaser .content-logo-img').styles(
        width: 5.5.rem,
        maxWidth: 5.5.rem,
      ),
    ]),
  ];
}
