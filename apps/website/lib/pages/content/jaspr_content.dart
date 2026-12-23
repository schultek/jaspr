import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../components/code_window/code_window.dart';
import '../../components/gradient_border.dart';
import '../../components/icon.dart';
import '../../components/link_button.dart';
import '../../constants/theme.dart';
import '../home/0_hero/components/install_command.dart';

class JasprContent extends StatelessComponent {
  const JasprContent({super.key});

  @override
  Component build(BuildContext context) {
    return div(classes: 'content-page', [
      // Hero Section
      div(classes: 'cp-hero', [
        div(classes: 'cp-hero-logo', [
          img(
            src: '/images/jaspr_content_logo.svg',
            alt: 'Jaspr Content Logo',
            classes: 'cp-hero-logo-img',
          ),
        ]),
        span(classes: 'caption2 text-gradient', [.text('STATIC SITES & DOCUMENTATION')]),
        h1([
          span(classes: 'text-gradient', [.text('Jaspr Content')]),
          br(),
          .text('The VitePress & Astro for Dart'),
        ]),
        p(classes: 'cp-subtitle', [
          .text(
            'Build documentation sites and blogs with standard Markdown, YAML frontmatter, '
            'and interactive Dart components.',
          ),
        ]),
        div(classes: 'cp-actions', [
          LinkButton.filled(
            label: 'Read the Documentation',
            icon: 'book-open',
            to: 'https://docs.jaspr.site/content',
            target: .blank,
          ),
          LinkButton.outlined(
            label: 'View on pub.dev',
            icon: 'external-link',
            to: 'https://pub.dev/packages/jaspr_content',
            target: .blank,
          ),
          LinkButton.outlined(
            label: 'Read Case Study',
            icon: 'arrow-right',
            to: '/case-studies/flutter-dart',
          ),
        ]),
      ]),

      // Features Grid
      div(classes: 'cp-section', [
        div(classes: 'cp-section-header', [
          span(classes: 'caption text-gradient', [.text('Features')]),
          h2([.text('Everything You Need for Content Sites')]),
          p([.text('From focused developer blogs to multi-thousand-page documentation portals.')]),
        ]),
        div(classes: 'cp-features-grid', [
          _featureCard(
            icon: 'file-text',
            title: 'Markdown & YAML Frontmatter',
            description: 'Author pages in standard Markdown with structured YAML frontmatter for titles, SEO metadata, layouts, and shared site data.',
          ),
          _featureCard(
            icon: 'code',
            title: 'Embedded Dart Components',
            description: 'Drop custom Jaspr components into Markdown as HTML-style tags for tabs, callouts, or interactive demos.',
          ),
          _featureCard(
            icon: 'zap',
            title: 'Zero-JS Static Generation',
            description: 'Pre-render thousands of routes at build time into clean semantic HTML and CSS, shipping client JS only for explicit @client islands.',
          ),
          _featureCard(
            icon: 'layers',
            title: 'Typed Layouts & Themes',
            description:
                'Write headers, sidebars, and page layouts in type-safe Dart instead of brittle template languages.',
          ),
          _featureCard(
            icon: 'trophy',
            title: 'Built-In SEO & Metadata',
            description: 'Generate clean URLs, sitemaps, OpenGraph tags, and structured metadata directly from your page and site YAML data.',
          ),
          _featureCard(
            icon: 'cpu',
            title: 'Code Blocks & Extensions',
            description: 'Syntax highlighting, table of contents generation, custom parsers, and secondary outputs like llms.txt or RSS feeds.',
          ),
        ]),
      ]),

      // Side-by-Side Code Preview Section
      div(classes: 'cp-section cp-code-section', [
        div(classes: 'cp-section-header', [
          span(classes: 'caption text-gradient', [.text('Simplicity by Design')]),
          h2([.text('Write Markdown, Configure in Dart')]),
          p([
            .text(
              'Drop files into content/ and let ContentApp handle parsing, routing, layouts, and custom components.',
            ),
          ]),
        ]),
        div(classes: 'cp-code-grid', [
          CodeWindow(
            name: 'content/getting-started.md',
            language: 'markdown',
            source: '''
---
title: Getting Started with Jaspr
description: Build your first site in Dart.
layout: docs
---

# Welcome to Jaspr

Jaspr brings the **productivity of Dart**
to content-driven websites.

<Counter initialCount="5" />

```dart
void main() {
  runApp(App());
}
```
''',
          ),
          CodeWindow(
            name: 'lib/main.server.dart',
            language: 'dart',
            source: '''
import 'package:jaspr/server.dart';
import 'package:jaspr_content/jaspr_content.dart';

void main() {
  Jaspr.initializeApp(options: defaultServerOptions);

  runApp(
    ContentApp(
      parsers: [MarkdownParser()],
      layouts: [DocsLayout()],
      components: [
        CustomComponent(
          pattern: 'Counter',
          builder: (name, attrs, child) => Counter(
            initialCount: int.tryParse(attrs['initialCount'] ?? '') ?? 0,
          ),
        ),
      ],
    ),
  );
}
''',
          ),
        ]),
      ]),

      // Getting Started Callout
      div(classes: 'cp-cta-box', [
        GradientBorder(
          radius: 16,
          fixed: true,
          child: div(classes: 'cp-cta-inner', [
            span(classes: 'caption2 text-gradient', [.text('GET STARTED TODAY')]),
            h3([.text('Start Building with Jaspr Content')]),
            p([
              .text(
                'Add jaspr_content to your project and build your next docs site or blog in Dart.',
              ),
            ]),
            InstallCommand(command: 'dart pub add jaspr_content'),
            div(classes: 'cp-cta-actions', [
              LinkButton.filled(
                label: 'Read Documentation',
                icon: 'book-open',
                to: 'https://docs.jaspr.site/content',
                target: .blank,
              ),
              LinkButton.outlined(
                label: 'Explore Consulting',
                icon: 'arrow-right',
                to: '/consulting',
              ),
            ]),
          ]),
        ),
      ]),
    ]);
  }

  Component _featureCard({
    required String icon,
    required String title,
    required String description,
  }) {
    return div(classes: 'cp-feature-card', [
      div(classes: 'cp-icon-box', [Icon(icon, size: 1.3.rem)]),
      h4([.text(title)]),
      p([.text(description)]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.content-page', [
      css('&').styles(
        position: .relative(),
        display: .flex,
        flexDirection: .column,
        alignItems: .center,
        padding: .only(bottom: 6.rem),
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
      css('.cp-hero', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          justifyContent: .center,
          alignItems: .center,
          textAlign: .center,
          minHeight: 100.vh,
          maxWidth: 52.rem,
          padding: .only(left: contentPadding, right: contentPadding, top: 8.rem, bottom: 4.rem),
          margin: .only(bottom: 2.rem),
          boxSizing: .borderBox,
        ),
        css('.cp-hero-logo', [
          css('&').styles(
            display: .flex,
            alignItems: .center,
            justifyContent: .center,
            padding: .symmetric(horizontal: 1.5.rem, vertical: 0.9.rem),
            margin: .only(bottom: 0.9.rem),
            radius: .circular(20.px),
            raw: {
              'background':
                  'radial-gradient(circle, rgba(0, 102, 180, 0.14) 0%, rgba(9, 56, 126, 0.04) 52%, transparent 74%)',
            },
          ),
          css('.cp-hero-logo-img').styles(
            height: 6.5.rem,
            width: .auto,
            display: .block,
            raw: {
              'filter': 'drop-shadow(0 12px 24px rgba(0, 0, 0, 0.15))',
            },
          ),
        ]),
        css('h1').styles(
          fontSize: 3.2.rem,
          fontWeight: .w800,
          lineHeight: 1.15.em,
          margin: .only(top: 0.6.rem, bottom: 1.2.rem),
          raw: {'text-wrap': 'balance'},
        ),
        css('.cp-subtitle').styles(
          fontSize: 1.2.rem,
          color: textDark,
          lineHeight: 1.65.em,
          margin: .only(bottom: 2.2.rem),
          raw: {'text-wrap': 'balance'},
        ),
        css('.cp-actions').styles(
          display: .flex,
          flexWrap: .wrap,
          gap: .all(1.rem),
          justifyContent: .center,
        ),
      ]),
      css('.cp-section', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          alignItems: .center,
          maxWidth: maxContentWidth,
          padding: .symmetric(horizontal: contentPadding),
          margin: .only(bottom: 5.5.rem),
          boxSizing: .borderBox,
          width: 100.percent,
        ),
      ]),
      css('.cp-section-header', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          alignItems: .center,
          textAlign: .center,
          maxWidth: 44.rem,
          margin: .only(bottom: 3.rem),
        ),
        css('h2').styles(
          fontSize: 2.3.rem,
          fontWeight: .w700,
          margin: .only(top: 0.4.rem, bottom: 0.6.rem),
          raw: {'text-wrap': 'balance'},
        ),
        css('p').styles(
          fontSize: 1.05.rem,
          color: textDim,
          lineHeight: 1.55.em,
          margin: .zero,
          raw: {'text-wrap': 'balance'},
        ),
      ]),
      css('.cp-features-grid', [
        css('&').styles(
          display: .grid,
          width: 100.percent,
          gap: .all(1.5.rem),
          raw: {'grid-template-columns': 'repeat(3, minmax(0, 1fr))'},
        ),
      ]),
      css('.cp-feature-card', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          padding: .all(1.9.rem),
          backgroundColor: surface,
          border: .all(color: borderColor, width: 1.px),
          radius: .circular(14.px),
          height: 100.percent,
          boxSizing: .borderBox,
          transition: Transition.combine([
            Transition('border-color', duration: 200.ms, curve: .easeOut),
            Transition('transform', duration: 200.ms, curve: .easeOut),
          ]),
        ),
        css('&:hover').styles(
          border: .all(color: borderColor2, width: 1.px),
          transform: .translate(y: (-2).px),
        ),
        css('.cp-icon-box').styles(
          width: 2.7.rem,
          height: 2.7.rem,
          radius: .circular(10.px),
          display: .flex,
          alignItems: .center,
          justifyContent: .center,
          backgroundColor: primaryFaded,
          color: primaryMid,
          margin: .only(bottom: 1.15.rem),
        ),
        css('h4').styles(
          fontSize: 1.15.rem,
          fontWeight: .w700,
          color: textBlack,
          margin: .only(top: .zero, bottom: 0.5.rem),
        ),
        css('p').styles(
          fontSize: 0.95.rem,
          color: textDark,
          lineHeight: 1.55.em,
          margin: .zero,
        ),
      ]),
      css('.cp-code-section', [
        css('.cp-code-grid').styles(
          display: .grid,
          width: 100.percent,
          gap: .all(1.5.rem),
          alignItems: .stretch,
          raw: {'grid-template-columns': 'repeat(2, minmax(0, 1fr))'},
        ),
        css('.cp-code-grid > *').styles(minWidth: .zero),
      ]),
      css('.cp-cta-box', [
        css('&').styles(
          width: 100.percent,
          maxWidth: 48.rem,
          padding: .symmetric(horizontal: contentPadding),
          boxSizing: .borderBox,
        ),
        css('.cp-cta-inner').styles(
          display: .flex,
          flexDirection: .column,
          padding: .all(3.rem),
          backgroundColor: surface,
          radius: .circular(16.px),
          textAlign: .center,
          alignItems: .center,
        ),
        css('h3').styles(
          fontSize: 2.rem,
          fontWeight: .w800,
          margin: .only(top: 0.5.rem, bottom: 0.8.rem),
          raw: {'text-wrap': 'balance'},
        ),
        css('p').styles(
          maxWidth: 36.rem,
          fontSize: 1.05.rem,
          color: textDark,
          lineHeight: 1.6.em,
          margin: .only(bottom: 1.5.rem),
          raw: {'text-wrap': 'balance'},
        ),
        css('.install-jaspr').styles(margin: .only(bottom: 1.8.rem)),
        css('.cp-cta-actions').styles(
          display: .flex,
          flexWrap: .wrap,
          gap: .all(1.rem),
          justifyContent: .center,
        ),
      ]),
    ]),
    css.media(.screen(maxWidth: 960.px), [
      css('.content-page .cp-section .cp-features-grid').styles(
        raw: {'grid-template-columns': 'repeat(2, minmax(0, 1fr))'},
      ),
      css('.content-page .cp-code-section .cp-code-grid').styles(
        raw: {'grid-template-columns': '1fr'},
      ),
    ]),
    css.media(.screen(maxWidth: 820.px), [
      css('.content-page .cp-cta-box').styles(
        maxWidth: 100.percent,
        padding: .zero,
      ),
      css('.content-page .cp-cta-box .gradient-border').styles(display: .none),
      css('.content-page .cp-cta-box .cp-cta-inner').styles(
        alignItems: .start,
        textAlign: .start,
        padding: .symmetric(horizontal: 1.75.rem, vertical: 2.25.rem),
        radius: .circular(.zero),
        border: .all(color: borderColor, width: 1.px),
        raw: {'border-left': '0', 'border-right': '0'},
      ),
      css('.content-page .cp-cta-box h3').styles(
        raw: {'text-wrap': 'wrap'},
      ),
      css('.content-page .cp-cta-box p').styles(
        raw: {'text-wrap': 'wrap'},
      ),
      css('.content-page .cp-cta-box .cp-cta-actions').styles(
        justifyContent: .start,
      ),
    ]),
    css.media(.screen(maxWidth: 750.px), [
      css('.content-page .cp-hero .cp-hero-logo .cp-hero-logo-img').styles(height: 5.rem),
      css('.content-page .cp-hero h1').styles(fontSize: 2.2.rem),
      css('.content-page .cp-hero .cp-nowrap').styles(whiteSpace: .normal),
      css('.content-page .cp-hero .cp-subtitle').styles(fontSize: 1.05.rem),
      css('.content-page .cp-section .cp-section-header h2').styles(fontSize: 1.75.rem),
      css('.content-page .cp-section .cp-features-grid').styles(
        raw: {'grid-template-columns': '1fr'},
      ),
    ]),
    css.media(.all(maxWidth: mobileBreakpoint), [
      css('.content-page .cp-hero').styles(minHeight: 95.vh),
    ]),
  ];
}
