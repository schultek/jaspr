import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../components/code_window/code_window.dart';
import '../../components/gradient_border.dart';
import '../../components/icon.dart';
import '../../components/link_button.dart';
import '../../constants/theme.dart';

class CaseStudy extends StatelessComponent {
  const CaseStudy({super.key});

  @override
  Component build(BuildContext context) {
    return div(classes: 'case-study-page', [
      // Hero Section
      div(classes: 'cs-hero', [
        div(classes: 'cs-badge-row', [
          span(classes: 'caption2 text-gradient', [.text('CASE STUDY')]),
        ]),
        h1([
          .text('How Google Rebuilt Flutter & Dart’s Web Presence with '),
          span(classes: 'text-gradient', [.text('Jaspr')]),
        ]),
        p(classes: 'cs-subtitle', [
          .text(
            'How the Flutter and Dart teams consolidated over 3,900 pages across '
            'flutter.dev, docs.flutter.dev, and dart.dev from fragmented JS and Python tooling '
            'into a single Dart codebase.',
          ),
        ]),
      ]),

      // Visual Showcase of the Migrated Properties
      div(classes: 'cs-sites-section', [
        div(classes: 'cs-sites-grid', [
          _sitePreviewCard(
            domain: 'flutter.dev',
            role: 'Product showcase & landing pages',
            image: 'images/showcase/flutter_dev.png',
            url: 'https://flutter.dev',
          ),
          _sitePreviewCard(
            domain: 'docs.flutter.dev',
            role: 'Official guides, cookbooks & reference docs',
            image: 'images/showcase/flutter_docs.png',
            url: 'https://docs.flutter.dev',
          ),
          _sitePreviewCard(
            domain: 'dart.dev',
            role: 'Language docs & interactive learning',
            image: 'images/showcase/dart_dev.png',
            url: 'https://dart.dev',
          ),
          _sitePreviewCard(
            domain: 'flutter.dev/blog',
            role: 'Engineering blog & release updates',
            image: 'images/showcase/flutter_blog.png',
            url: 'https://flutter.dev/blog',
          ),
        ]),
      ]),

      // Narrative + Architecture Visualization
      div(classes: 'cs-body', [
        section(classes: 'cs-chapter', [
          span(classes: 'caption2 text-gradient', [.text('01 / THE CHALLENGE')]),
          h2([.text('Fragmented Tooling Across Massive Documentation Portals')]),
          p([
            .text(
              'flutter.dev, dart.dev, and docs.flutter.dev serve over a million developers every month. '
              'Over the years, those sites accumulated a mix of Eleventy (11ty), Node.js, Python, and custom JavaScript build scripts.',
            ),
          ]),
          p([
            .text(
              'For engineers who work in Dart and Flutter all day, every docs update meant context-switching '
              'into unfamiliar tooling. Sharing layouts across sites was awkward, and embedding interactive '
              'tutorials inside Markdown meant fighting brittle client-side scripts.',
            ),
          ]),

          // Before vs After Architecture Visualization
          div(classes: 'cs-arch-compare', [
            div(classes: 'arch-panel arch-before', [
              div(classes: 'arch-panel-header', [
                span(classes: 'arch-badge arch-badge-before', [.text('BEFORE')]),
                h4([.text('Fragmented Multi-Language Pipeline')]),
              ]),
              div(classes: 'arch-nodes', [
                div(classes: 'arch-node-split', [
                  div(classes: 'arch-node', [
                    Icon('file-text', size: 1.rem),
                    span([.text('Markdown')]),
                  ]),
                  div(classes: 'arch-node', [
                    Icon('code', size: 1.rem),
                    span([.text('HTML Templates')]),
                  ]),
                ]),
                div(classes: 'arch-arrow', [.text('↓')]),
                div(classes: 'arch-node-group', [
                  span(classes: 'arch-chip', [.text('Eleventy (11ty)')]),
                  span(classes: 'arch-chip', [.text('Python')]),
                  span(classes: 'arch-chip', [.text('JS Build Glue')]),
                ]),
                div(classes: 'arch-arrow', [.text('↓')]),
                div(classes: 'arch-node arch-node-muted', [
                  span([.text('Siloed themes, duplicated layouts & context switching')]),
                ]),
              ]),
            ]),
            div(classes: 'arch-panel arch-after', [
              div(classes: 'arch-panel-header', [
                span(classes: 'arch-badge arch-badge-after', [.text('AFTER')]),
                h4([.text('Unified Dart Pipeline with Jaspr')]),
              ]),
              div(classes: 'arch-nodes', [
                div(classes: 'arch-node arch-node-accent', [
                  Icon('file-text', size: 1.rem),
                  span([.text('Markdown + YAML + Embedded Dart Components')]),
                ]),
                div(classes: 'arch-arrow arch-arrow-accent', [.text('↓')]),
                div(classes: 'arch-node-group', [
                  span(classes: 'arch-chip arch-chip-accent', [.text('jaspr_content')]),
                  span(classes: 'arch-chip arch-chip-accent', [.text('Jaspr SSG')]),
                  span(classes: 'arch-chip arch-chip-accent', [.text('@client Islands')]),
                ]),
                div(classes: 'arch-arrow arch-arrow-accent', [.text('↓')]),
                div(classes: 'arch-node arch-node-accent', [
                  Icon('zap', size: 1.rem),
                  span([.text('Static HTML & CSS + surgical hydration in pure Dart')]),
                ]),
              ]),
            ]),
          ]),
        ]),

        section(classes: 'cs-chapter', [
          span(classes: 'caption2 text-gradient', [.text('02 / THE SOLUTION')]),
          h2([.text('Consolidating on Jaspr & jaspr_content')]),
          p([
            .text(
              'Working with Google’s developer relations and docs engineers, I evolved Jaspr and '
              'built jaspr_content to handle multi-thousand-page sites in Dart. Layouts, '
              'navigation, code blocks, and interactive widgets all live in the same language as Flutter.',
            ),
          ]),

          // Interactive Split: Technical Pillars + Live Markdown Example
          div(classes: 'cs-solution-split', [
            div(classes: 'cs-pillars-list', [
              div(classes: 'cs-pillar-item', [
                div(classes: 'cs-pillar-icon', [Icon('layers', size: 1.2.rem)]),
                div(classes: 'cs-pillar-copy', [
                  h4([.text('Built for Large Sites')]),
                  p([
                    .text(
                      'jaspr_content parses Markdown, frontmatter, and shared data files into strongly typed Dart page trees in milliseconds, '
                      'supporting custom themes, table-of-contents generation, and multi-site asset sharing.',
                    ),
                  ]),
                ]),
              ]),
              div(classes: 'cs-pillar-item', [
                div(classes: 'cs-pillar-icon', [Icon('code', size: 1.2.rem)]),
                div(classes: 'cs-pillar-copy', [
                  h4([.text('Interactive Dart Inside Markdown')]),
                  p([
                    .text(
                      'Authors drop live Jaspr components straight into Markdown, powering the interactive tutorials on ',
                    ),
                    a(
                      href: 'https://dart.dev/learn',
                      target: .blank,
                      attributes: {'rel': 'noopener noreferrer'},
                      [.text('dart.dev/learn')],
                    ),
                    .text(' and '),
                    a(
                      href: 'https://docs.flutter.dev/learn',
                      target: .blank,
                      attributes: {'rel': 'noopener noreferrer'},
                      [.text('docs.flutter.dev/learn')],
                    ),
                    .text('.'),
                  ]),
                ]),
              ]),
              div(classes: 'cs-pillar-item', [
                div(classes: 'cs-pillar-icon', [Icon('zap', size: 1.2.rem)]),
                div(classes: 'cs-pillar-copy', [
                  h4([.text('Zero-Overhead Static HTML by Default')]),
                  p([
                    .text(
                      'Every route compiles to clean, semantic HTML and CSS at build time. Client-side JavaScript is shipped '
                      'only for explicit @client islands like theme toggles, tabs, and interactive widgets.',
                    ),
                  ]),
                ]),
              ]),
              div(classes: 'cs-pillar-item', [
                div(classes: 'cs-pillar-icon', [Icon('wrench', size: 1.2.rem)]),
                div(classes: 'cs-pillar-copy', [
                  h4([.text('Familiar Dart Tooling')]),
                  p([
                    .text(
                      'Contributors use standard Dart tooling (dart analyze, dart format, and pub packages) '
                      'instead of maintaining 11ty, Node.js, and Python dependencies.',
                    ),
                  ]),
                ]),
              ]),
            ]),
            div(classes: 'cs-code-demo', [
              CodeWindow(
                name: 'content/learn/tutorial.md',
                language: 'markdown',
                source: '''
---
title: Interactive Dart Tutorial
layout: learn
---

# Build Your First App

```dart
void main() {
  print('Hello from Jaspr!');
}
```

Embed live Jaspr components right
alongside standard Markdown prose:

<Quiz 
  title="Check your understanding" 
  id="first-app" 
/>
''',
              ),
              p(classes: 'cs-code-caption', [
                .text(
                  'Real Dart components render as custom tags inside Markdown and hydrate selectively in the browser.',
                ),
              ]),
            ]),
          ]),
        ]),

        section(classes: 'cs-chapter', [
          span(classes: 'caption2 text-gradient', [.text('03 / THE OUTCOME')]),
          h2([.text('Production Reliability & Open-Source Impact')]),
          p([
            .text(
              'The unified Jaspr stack now serves over a million monthly active developers across flutter.dev, '
              'docs.flutter.dev, and dart.dev. Any Flutter or Dart engineer can open a pull request to update docs, '
              'add an interactive guide, or refine site layouts using the tools they already know.',
            ),
          ]),
          p([
            .text(
              'Just as importantly, migrating a codebase of this scale stress-tested Jaspr and Jaspr Content in production. '
              'This directly shaped the build performance, component embedding, and layout APIs that every Jaspr '
              'developer benefits from today.',
            ),
          ]),
          blockquote(classes: 'cs-quote', [
            div(classes: 'cs-quote-mark', [.text('“')]),
            p([
              .text(
                'Migrating to Jaspr has been a huge unlock for delivering the right experience to the millions of '
                'developers who visit our sites. We were able to consolidate all our web assets and move faster than '
                'ever before, helping us keep up with our growing community.',
              ),
            ]),
            a(
              href: 'https://x.com/AbdallahSh07',
              target: .blank,
              attributes: {'rel': 'noopener noreferrer'},
              classes: 'cs-quote-footer',
              [
                img(
                  src: '/images/testimonials/abdallah_shaban.jpg',
                  alt: 'Abdallah Shaban',
                  width: 44,
                  height: 44,
                  classes: 'cs-quote-avatar',
                ),
                div([
                  div(classes: 'cs-quote-name', [.text('Abdallah Shaban')]),
                  div(classes: 'cs-quote-role', [.text('Outbound Product Manager @ Google')]),
                ]),
              ],
            ),
          ]),
        ]),

        // Further Reading / Blog Links
        div(classes: 'cs-readmore', [
          div(classes: 'cs-readmore-header', [
            span(classes: 'caption2 text-gradient', [.text('READ MORE')]),
            h3([.text('Dive Deeper Into the Migration')]),
          ]),
          div(classes: 'cs-readmore-grid', [
            _readMoreCard(
              icon: 'newspaper',
              source: 'Flutter Blog',
              title: 'How Google rebuilt Flutter’s web presence with Dart and Jaspr',
              summary: 'Behind-the-scenes post from the Flutter team on architecture, build speed, and tooling.',
              cta: 'Read article',
              url: 'https://flutter.dev/blog/we-rebuilt-flutters-websites-with-dart-and-jaspr',
            ),
            _readMoreCard(
              icon: 'book-open',
              source: 'Google Open Source Blog',
              title: 'Jaspr: Why web development in Dart might just be a good idea',
              summary: 'An engineering deep dive into why Google chose Jaspr for Dart and Flutter websites.',
              cta: 'Read article',
              url: 'https://opensource.googleblog.com/2026/04/jaspr-why-web-development-in-dart-might-just-be-a-good-idea.html',
            ),
            _readMoreCard(
              icon: 'custom-github',
              source: 'flutter/website',
              title: 'Explore the production source repository on GitHub',
              summary: 'Inspect the real Jaspr layouts, Markdown pages, and components powering Flutter’s docs.',
              cta: 'View repository',
              url: 'https://github.com/flutter/website',
            ),
          ]),
        ]),
      ]),

      // CTA Box for Consulting (from Jaspr team perspective)
      div(classes: 'cs-cta-box', [
        GradientBorder(
          radius: 16,
          fixed: true,
          child: div(classes: 'cs-cta-inner', [
            span(classes: 'caption2 text-gradient', [.text('WORK WITH THE JASPR CREATOR')]),
            h3([.text('Planning a Web Project in Dart?')]),
            p([
              .text(
                'If you’re migrating a site to Jaspr, bringing a Flutter team onto the web, '
                'or planning a new Dart architecture, I can help you get there faster.',
              ),
            ]),
            div(classes: 'cs-cta-actions', [
              LinkButton.filled(
                label: 'Explore Consulting Services',
                icon: 'arrow-right',
                to: '/consulting',
              ),
              LinkButton.outlined(
                label: 'Get in Touch',
                icon: 'send',
                to: 'mailto:kilian@schultek.dev?subject=Jaspr%20Project%20Inquiry',
              ),
            ]),
          ]),
        ),
      ]),
    ]);
  }

  Component _readMoreCard({
    required String icon,
    required String source,
    required String title,
    required String summary,
    required String cta,
    required String url,
  }) {
    return a(
      href: url,
      target: .blank,
      attributes: {'rel': 'noopener noreferrer'},
      classes: 'cs-readmore-card',
      [
        div(classes: 'cs-readmore-top', [
          div(classes: 'cs-readmore-meta', [
            span(classes: 'cs-readmore-icon', [Icon(icon, size: 1.05.rem)]),
            span(classes: 'cs-readmore-source mono', [.text(source)]),
          ]),
          div(classes: 'cs-readmore-title', [.text(title)]),
          p(classes: 'cs-readmore-summary', [.text(summary)]),
        ]),
        div(classes: 'cs-readmore-cta', [
          span([.text(cta)]),
          Icon('external-link', size: 0.85.rem),
        ]),
      ],
    );
  }

  Component _sitePreviewCard({
    required String domain,
    required String role,
    required String image,
    required String url,
  }) {
    return a(
      href: url,
      target: .blank,
      attributes: {'rel': 'noopener noreferrer'},
      classes: 'cs-site-card',
      [
        div(classes: 'cs-site-chrome', [
          div(classes: 'cs-chrome-dots', [
            span([]),
            span([]),
            span([]),
          ]),
          span(classes: 'cs-chrome-domain mono', [.text(domain)]),
          Icon('external-link', size: 0.75.rem),
        ]),
        div(classes: 'cs-site-img-wrap', [
          img(
            src: image,
            alt: '$domain screenshot',
            classes: 'cs-site-img',
          ),
        ]),
        div(classes: 'cs-site-footer', [
          span([.text(role)]),
        ]),
      ],
    );
  }

  @css
  static List<StyleRule> get styles => [
    css('.case-study-page', [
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
      css('.cs-hero', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          alignItems: .center,
          textAlign: .center,
          maxWidth: 54.rem,
          padding: .symmetric(horizontal: contentPadding),
          margin: .only(bottom: 3.5.rem),
          boxSizing: .borderBox,
        ),
        css('.cs-badge-row').styles(
          display: .flex,
          flexWrap: .wrap,
          justifyContent: .center,
          alignItems: .center,
          gap: .all(0.75.rem),
          margin: .only(bottom: 1.1.rem),
        ),
        css('.cs-pill').styles(
          padding: .symmetric(horizontal: 0.75.rem, vertical: 0.25.rem),
          radius: .circular(20.px),
          fontSize: 0.8.rem,
          fontWeight: .w600,
          color: textDark,
          border: .all(color: borderColor2, width: 1.px),
          backgroundColor: surfaceLow,
        ),
        css('h1').styles(
          fontSize: 3.1.rem,
          fontWeight: .w800,
          lineHeight: 1.15.em,
          margin: .only(bottom: 1.2.rem),
          raw: {'text-wrap': 'balance'},
        ),
        css('.cs-subtitle').styles(
          fontSize: 1.2.rem,
          color: textDark,
          lineHeight: 1.65.em,
          margin: .zero,
          raw: {'text-wrap': 'balance'},
        ),
      ]),
      // Four sites showcase grid
      css('.cs-sites-section', [
        css('&').styles(
          width: 100.percent,
          maxWidth: maxContentWidth,
          padding: .symmetric(horizontal: contentPadding),
          margin: .only(bottom: 4.rem),
          boxSizing: .borderBox,
        ),
        css('.cs-sites-grid').styles(
          display: .grid,
          gap: .all(1.25.rem),
          raw: {'grid-template-columns': 'repeat(4, minmax(0, 1fr))'},
        ),
        css('.cs-site-card', [
          css('&').styles(
            display: .flex,
            flexDirection: .column,
            backgroundColor: surface,
            border: .all(color: borderColor, width: 1.px),
            radius: .circular(12.px),
            overflow: .hidden,
            textDecoration: .none,
            color: textDim,
            transition: Transition.combine([
              Transition('transform', duration: 220.ms, curve: .easeOut),
              Transition('border-color', duration: 220.ms, curve: .easeOut),
              Transition('box-shadow', duration: 220.ms, curve: .easeOut),
            ]),
          ),
          css('&:hover').styles(
            transform: .translate(y: (-4).px),
            border: .all(color: borderColor2, width: 1.px),
            shadow: .new(offsetX: .zero, offsetY: 12.px, blur: 24.px, color: shadowColor2),
          ),
          css('.cs-site-chrome').styles(
            display: .flex,
            alignItems: .center,
            justifyContent: .spaceBetween,
            padding: .symmetric(horizontal: 0.75.rem, vertical: 0.55.rem),
            backgroundColor: surfaceLow,
            border: .only(
              bottom: .new(color: borderColor, width: 1.px),
            ),
            gap: .column(0.5.rem),
            fontSize: 0.75.rem,
          ),
          css('.cs-chrome-dots', [
            css('&').styles(
              display: .flex,
              gap: .column(0.25.rem),
              flex: .shrink(0),
            ),
            css('span').styles(
              width: 7.px,
              height: 7.px,
              radius: .circular(100.percent),
              backgroundColor: borderColor2,
              display: .block,
            ),
          ]),
          css('.cs-chrome-domain').styles(
            fontSize: 0.74.rem,
            color: textBlack,
            fontWeight: .w600,
            overflow: .hidden,
            textOverflow: .ellipsis,
            whiteSpace: .noWrap,
          ),
          css('.cs-site-img-wrap').styles(
            width: 100.percent,
            aspectRatio: .new(16, 10),
            overflow: .hidden,
            backgroundColor: surfaceLowest,
          ),
          css('.cs-site-img').styles(
            width: 100.percent,
            height: 100.percent,
            display: .block,
            raw: {'object-fit': 'cover', 'object-position': 'top center'},
          ),
          css('.cs-site-footer').styles(
            padding: .symmetric(horizontal: 0.85.rem, vertical: 0.65.rem),
            fontSize: 0.82.rem,
            color: textDim,
            lineHeight: 1.35.em,
          ),
        ]),
      ]),
      // Main narrative body
      css('.cs-body', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          width: 100.percent,
          maxWidth: maxContentWidth,
          padding: .symmetric(horizontal: contentPadding),
          boxSizing: .borderBox,
          gap: .row(5.rem),
        ),
        css('.cs-chapter', [
          css('&').styles(
            display: .flex,
            flexDirection: .column,
            alignItems: .stretch,
          ),
          css('h2').styles(
            fontSize: 2.1.rem,
            fontWeight: .w700,
            color: textBlack,
            margin: .only(top: 0.45.rem, bottom: 1.1.rem),
            maxWidth: 46.rem,
            raw: {'text-wrap': 'balance'},
          ),
          css('& > p').styles(
            fontSize: 1.08.rem,
            lineHeight: 1.7.em,
            color: textDark,
            margin: .only(top: .zero, bottom: 1.1.rem),
            maxWidth: 46.rem,
          ),
        ]),
      ]),
      // Before vs After Architecture Comparison
      css('.cs-arch-compare', [
        css('&').styles(
          display: .grid,
          gap: .all(1.5.rem),
          margin: .only(top: 1.5.rem),
          raw: {'grid-template-columns': 'repeat(2, minmax(0, 1fr))'},
        ),
        css('.arch-panel', [
          css('&').styles(
            display: .flex,
            flexDirection: .column,
            padding: .all(1.75.rem),
            radius: .circular(14.px),
            border: .all(color: borderColor, width: 1.px),
            backgroundColor: surface,
            boxSizing: .borderBox,
          ),
          css('&.arch-after').styles(
            border: .all(color: primaryMid, width: 1.px),
            raw: {
              'background': 'linear-gradient(180deg, ${primaryFaded.value} 0%, ${surface.value} 100%)',
            },
          ),
        ]),
        css('.arch-panel-header', [
          css('&').styles(
            display: .flex,
            alignItems: .center,
            gap: .column(0.75.rem),
            margin: .only(bottom: 1.25.rem),
          ),
          css('h4').styles(
            fontSize: 1.05.rem,
            fontWeight: .w700,
            margin: .zero,
            color: textBlack,
          ),
        ]),
        css('.arch-badge').styles(
          padding: .symmetric(horizontal: 0.55.rem, vertical: 0.2.rem),
          radius: .circular(6.px),
          fontSize: 0.7.rem,
          fontWeight: .w800,
          letterSpacing: 0.06.em,
          flex: .shrink(0),
        ),
        css('.arch-badge-before').styles(
          backgroundColor: surfaceLow,
          color: textDim,
          border: .all(color: borderColor2, width: 1.px),
        ),
        css('.arch-badge-after').styles(
          backgroundColor: primaryMid,
          color: Colors.white,
        ),
        css('.arch-nodes').styles(
          display: .flex,
          flexDirection: .column,
          alignItems: .stretch,
          gap: .row(0.55.rem),
        ),
        css('.arch-node').styles(
          display: .flex,
          alignItems: .center,
          justifyContent: .center,
          gap: .column(0.5.rem),
          padding: .symmetric(horizontal: 1.rem, vertical: 0.75.rem),
          radius: .circular(10.px),
          backgroundColor: surfaceLow,
          border: .all(color: borderColor, width: 1.px),
          fontSize: 0.9.rem,
          fontWeight: .w500,
          color: textBlack,
          textAlign: .center,
        ),
        css('.arch-node-muted').styles(
          color: textDim,
          fontSize: 0.85.rem,
        ),
        css('.arch-node-accent').styles(
          border: .all(color: primaryMidLow, width: 1.px),
          backgroundColor: surfaceLowest,
          color: textBlack,
        ),
        css('.arch-node-split').styles(
          display: .grid,
          gap: .all(0.55.rem),
          raw: {'grid-template-columns': 'repeat(2, minmax(0, 1fr))'},
        ),
        css('.arch-node-group').styles(
          display: .flex,
          flexWrap: .wrap,
          justifyContent: .center,
          gap: .all(0.5.rem),
        ),
        css('.arch-chip').styles(
          padding: .symmetric(horizontal: 0.75.rem, vertical: 0.45.rem),
          radius: .circular(8.px),
          backgroundColor: surfaceLow,
          border: .all(color: borderColor2, width: 1.px),
          fontSize: 0.82.rem,
          fontWeight: .w600,
          color: textDark,
        ),
        css('.arch-chip-accent').styles(
          backgroundColor: surfaceLowest,
          border: .all(color: primaryMidLow, width: 1.px),
          color: textBlack,
        ),
        css('.arch-arrow').styles(
          textAlign: .center,
          fontSize: 0.9.rem,
          color: textDim,
          fontWeight: .w700,
        ),
        css('.arch-arrow-accent').styles(color: primaryMid),
      ]),
      // Solution split: Pillars + CodeWindow
      css('.cs-solution-split', [
        css('&').styles(
          display: .grid,
          gap: .all(2.5.rem),
          margin: .only(top: 1.5.rem),
          alignItems: .start,
          raw: {'grid-template-columns': 'minmax(0, 1.1fr) minmax(0, 0.9fr)'},
        ),
        css('.cs-pillars-list').styles(
          display: .flex,
          flexDirection: .column,
          gap: .row(1.25.rem),
        ),
        css('.cs-pillar-item', [
          css('&').styles(
            display: .flex,
            alignItems: .start,
            gap: .column(1.rem),
            padding: .all(1.35.rem),
            radius: .circular(12.px),
            backgroundColor: surface,
            border: .all(color: borderColor, width: 1.px),
          ),
          css('.cs-pillar-icon').styles(
            width: 2.5.rem,
            height: 2.5.rem,
            radius: .circular(10.px),
            display: .flex,
            alignItems: .center,
            justifyContent: .center,
            backgroundColor: primaryFaded,
            color: primaryMid,
            flex: .shrink(0),
          ),
          css('.cs-pillar-copy', [
            css('&').styles(minWidth: .zero),
            css('h4').styles(
              fontSize: 1.05.rem,
              fontWeight: .w700,
              color: textBlack,
              margin: .only(top: .zero, bottom: 0.35.rem),
            ),
            css('p', [
              css('&').styles(
                fontSize: 0.94.rem,
                lineHeight: 1.55.em,
                color: textDark,
                margin: .zero,
              ),
              css('a').styles(
                color: primaryMidLow,
                fontWeight: .w500,
                textDecoration: TextDecoration(line: .underline),
                raw: {'text-underline-offset': '3px'},
              ),
              css('a:hover').styles(
                color: primaryLight,
              ),
            ]),
          ]),
        ]),
        css('.cs-code-demo', [
          css('&').styles(
            display: .flex,
            flexDirection: .column,
            minWidth: .zero,
          ),
          css('.cs-code-caption').styles(
            margin: .only(top: 0.85.rem, bottom: .zero),
            fontSize: 0.86.rem,
            color: textDim,
            textAlign: .center,
            lineHeight: 1.45.em,
          ),
        ]),
      ]),
      // Quote block
      css('.cs-quote', [
        css('&').styles(
          position: .relative(),
          padding: .all(2.25.rem),
          margin: .only(top: 1.5.rem, bottom: .zero),
          border: .all(color: borderColor, width: 1.px),
          backgroundColor: surface,
          radius: .circular(14.px),
          maxWidth: 46.rem,
        ),
        css('.cs-quote-mark').styles(
          fontSize: 3.5.rem,
          fontWeight: .w800,
          lineHeight: 0.7.em,
          color: primaryMid,
          opacity: 0.35,
          margin: .only(bottom: 0.6.rem),
        ),
        css('p').styles(
          fontSize: 1.2.rem,
          lineHeight: 1.6.em,
          color: textBlack,
          margin: .only(top: .zero, bottom: 1.4.rem),
          fontWeight: .w500,
        ),
        css('.cs-quote-footer', [
          css('&').styles(
            display: .inlineFlex,
            alignItems: .center,
            gap: .column(0.85.rem),
            textDecoration: .none,
            radius: .circular(8.px),
          ),
          css('&:hover .cs-quote-name').styles(color: primaryMid),
          css('&:focus-visible').styles(
            outline: .new(color: primaryMid, style: .solid, width: OutlineWidth(2.px), offset: 4.px),
          ),
        ]),
        css('.cs-quote-avatar').styles(
          width: 44.px,
          height: 44.px,
          radius: .circular(100.percent),
          border: .all(color: borderColor2, width: 1.px),
          flex: .shrink(0),
          raw: {'object-fit': 'cover'},
        ),
        css('.cs-quote-name').styles(
          fontSize: 0.98.rem,
          fontWeight: .w700,
          color: textBlack,
          transition: Transition('color', duration: 150.ms),
        ),
        css('.cs-quote-role').styles(
          fontSize: 0.86.rem,
          color: textDim,
        ),
      ]),
      // Further Reading cards
      css('.cs-readmore', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          gap: .row(1.25.rem),
        ),
        css('.cs-readmore-header', [
          css('h3').styles(
            fontSize: 1.5.rem,
            fontWeight: .w700,
            color: textBlack,
            margin: .only(top: 0.4.rem, bottom: .zero),
          ),
        ]),
        css('.cs-readmore-grid').styles(
          display: .grid,
          gap: .all(1.25.rem),
          raw: {'grid-template-columns': 'repeat(3, minmax(0, 1fr))'},
        ),
        css('.cs-readmore-card', [
          css('&').styles(
            display: .flex,
            flexDirection: .column,
            justifyContent: .spaceBetween,
            gap: .row(1.25.rem),
            padding: .all(1.5.rem),
            radius: .circular(14.px),
            backgroundColor: surface,
            border: .all(color: borderColor, width: 1.px),
            textDecoration: .none,
            transition: Transition.combine([
              Transition('transform', duration: 200.ms, curve: .easeOut),
              Transition('border-color', duration: 200.ms, curve: .easeOut),
              Transition('box-shadow', duration: 200.ms, curve: .easeOut),
            ]),
          ),
          css('&:hover', [
            css('&').styles(
              transform: .translate(y: (-3).px),
              border: .all(color: primaryMid, width: 1.px),
              shadow: .new(offsetX: .zero, offsetY: 10.px, blur: 24.px, color: shadowColor1),
            ),
            css('.cs-readmore-cta').styles(color: primaryMid),
          ]),
          css('.cs-readmore-top').styles(
            display: .flex,
            flexDirection: .column,
            gap: .row(0.75.rem),
          ),
          css('.cs-readmore-meta').styles(
            display: .flex,
            alignItems: .center,
            gap: .column(0.65.rem),
          ),
          css('.cs-readmore-icon').styles(
            display: .inlineFlex,
            alignItems: .center,
            justifyContent: .center,
            width: 2.15.rem,
            height: 2.15.rem,
            radius: .circular(8.px),
            backgroundColor: primaryFaded,
            color: primaryMid,
            flex: .shrink(0),
          ),
          css('.cs-readmore-source').styles(
            fontSize: 0.78.rem,
            fontWeight: .w600,
            color: textDim,
          ),
          css('.cs-readmore-title').styles(
            fontSize: 1.04.rem,
            fontWeight: .w700,
            lineHeight: 1.4.em,
            color: textBlack,
          ),
          css('.cs-readmore-summary').styles(
            margin: .zero,
            fontSize: 0.9.rem,
            lineHeight: 1.55.em,
            color: textDark,
          ),
          css('.cs-readmore-cta').styles(
            display: .inlineFlex,
            alignItems: .center,
            gap: .column(0.4.rem),
            fontSize: 0.86.rem,
            fontWeight: .w600,
            color: primaryMidLow,
            transition: Transition('color', duration: 200.ms),
          ),
        ]),
      ]),
      // Bottom CTA
      css('.cs-cta-box', [
        css('&').styles(
          width: 100.percent,
          maxWidth: maxContentWidth,
          padding: .symmetric(horizontal: contentPadding),
          margin: .only(top: 5.rem),
          boxSizing: .borderBox,
        ),
        css('.cs-cta-inner').styles(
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
          maxWidth: 38.rem,
          fontSize: 1.05.rem,
          color: textDark,
          lineHeight: 1.6.em,
          margin: .only(bottom: 2.rem),
          raw: {'text-wrap': 'balance'},
        ),
        css('.cs-cta-actions').styles(
          display: .flex,
          flexWrap: .wrap,
          gap: .all(1.rem),
          justifyContent: .center,
        ),
      ]),
    ]),
    css.media(.screen(maxWidth: 1020.px), [
      css('.case-study-page .cs-sites-section .cs-sites-grid').styles(
        raw: {'grid-template-columns': 'repeat(2, minmax(0, 1fr))'},
      ),
      css('.case-study-page .cs-metrics-section').styles(
        raw: {'grid-template-columns': 'repeat(2, minmax(0, 1fr))'},
      ),
      css('.case-study-page .cs-body .cs-solution-split').styles(
        raw: {'grid-template-columns': '1fr'},
      ),
    ]),
    css.media(.screen(maxWidth: 820.px), [
      css('.case-study-page .cs-cta-box').styles(
        maxWidth: 100.percent,
        padding: .zero,
        margin: .only(top: 4.rem),
      ),
      css('.case-study-page .cs-cta-box .gradient-border').styles(display: .none),
      css('.case-study-page .cs-cta-box .cs-cta-inner').styles(
        alignItems: .start,
        textAlign: .start,
        padding: .symmetric(horizontal: 1.75.rem, vertical: 2.25.rem),
        radius: .circular(.zero),
        border: .all(color: borderColor, width: 1.px),
        raw: {'border-left': '0', 'border-right': '0'},
      ),
      css('.case-study-page .cs-cta-box h3').styles(
        raw: {'text-wrap': 'wrap'},
      ),
      css('.case-study-page .cs-cta-box p').styles(
        raw: {'text-wrap': 'wrap'},
      ),
      css('.case-study-page .cs-cta-box .cs-cta-actions').styles(
        justifyContent: .start,
      ),
    ]),
    css.media(.screen(maxWidth: 750.px), [
      css('.case-study-page .cs-hero h1').styles(fontSize: 2.2.rem),
      css('.case-study-page .cs-hero .cs-subtitle').styles(fontSize: 1.05.rem),
      css('.case-study-page .cs-body .cs-arch-compare').styles(
        raw: {'grid-template-columns': '1fr'},
      ),
      css('.case-study-page .cs-body .cs-readmore .cs-readmore-grid').styles(
        raw: {'grid-template-columns': '1fr'},
      ),
      css('.case-study-page .cs-body .cs-chapter h2').styles(fontSize: 1.65.rem),
      css('.case-study-page .cs-cta-box h3').styles(fontSize: 1.5.rem),
    ]),
    css.media(.screen(maxWidth: 520.px), [
      css('.case-study-page .cs-sites-section .cs-sites-grid').styles(
        raw: {'grid-template-columns': '1fr'},
      ),
      css('.case-study-page .cs-metrics-section').styles(
        raw: {'grid-template-columns': '1fr'},
      ),
    ]),
  ];
}
