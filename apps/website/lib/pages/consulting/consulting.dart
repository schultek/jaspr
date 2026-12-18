import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../components/gradient_border.dart';
import '../../components/icon.dart';
import '../../components/link_button.dart';
import '../../constants/theme.dart';
import 'components/consulting_inquiry.dart';
import 'components/consulting_visuals.dart';

class Consulting extends StatelessComponent {
  const Consulting({super.key});

  @override
  Component build(BuildContext context) {
    return div(classes: 'consulting-page', [
      // Hero Section
      div(classes: 'cons-hero', [
        h1([
          span(classes: 'text-gradient', [.text('Jaspr & Dart Consulting')]),
          br(),
          .text('For Web & Full-Stack Flutter Teams'),
        ]),
        p(classes: 'cons-subtitle', [
          .text(
            'I work directly with engineering teams on web migrations, architecture reviews, and full-stack Dart applications '
            'spanning web, mobile, and backend. Shaped around your codebase and what you need to ship.',
          ),
        ]),
        div(classes: 'cons-hero-actions', [
          LinkButton.filled(
            label: 'Get in Touch',
            icon: 'send',
            to: '/consulting#get-in-touch',
          ),
          LinkButton.outlined(
            label: 'Read the Google Case Study',
            icon: 'arrow-right',
            to: '/case-studies/flutter-dart',
          ),
        ]),
      ]),

      // Ecosystem Proof Bar (honest framing: teams using Jaspr)
      div(classes: 'cons-proof-bar', [
        p(classes: 'proof-label', [.text('Jaspr is used in production by teams across the Dart ecosystem')]),
        div(classes: 'proof-links', [
          a(href: '/case-studies/flutter-dart', classes: 'proof-pill', [
            span([.text('Google • Flutter & Dart')]),
            Icon('arrow-right', size: 0.8.rem),
          ]),
          a(
            href: 'https://serverpod.dev',
            target: .blank,
            attributes: {'rel': 'noopener noreferrer'},
            classes: 'proof-pill',
            [
              span([.text('Serverpod')]),
            ],
          ),
          a(
            href: 'https://leancode.co',
            target: .blank,
            attributes: {'rel': 'noopener noreferrer'},
            classes: 'proof-pill',
            [
              span([.text('LeanCode')]),
            ],
          ),
          a(
            href: 'https://flutterfriends.dev',
            target: .blank,
            attributes: {'rel': 'noopener noreferrer'},
            classes: 'proof-pill',
            [
              span([.text('Flutter & Friends')]),
            ],
          ),
        ]),
      ]),

      // Why Teams Bring Me In
      div(classes: 'cons-section', [
        div(classes: 'cons-section-header', [
          span(classes: 'caption text-gradient', [.text('Why Jaspr')]),
          h2([.text('Keep your team in Dart, without compromising on web')]),
          p([
            .text(
              'Jaspr lets your team build real HTML and CSS websites and interactive web apps using Flutter-style Dart '
              'components. No separate stack or team required.',
            ),
          ]),
        ]),
        div(classes: 'cons-benefits-grid', [
          div(classes: 'cons-benefit-item', [
            div(classes: 'benefit-heading', [
              span(classes: 'benefit-icon', [Icon('code', size: 1.15.rem)]),
              h3([.text('One Language & Shared Logic')]),
            ]),
            p([
              .text(
                'Build everything from fast marketing pages to interactive web dashboards in Dart. Jaspr allows you to share models, validation, '
                'API clients, and backend logic directly with your Flutter app.',
              ),
            ]),
          ]),
          div(classes: 'cons-benefit-item', [
            div(classes: 'benefit-heading', [
              span(classes: 'benefit-icon', [Icon('globe', size: 1.15.rem)]),
              h3([.text('Real Web Speed & SEO')]),
            ]),
            p([
              .text(
                'Unlike canvas-rendered web apps, Jaspr outputs real HTML and CSS with pre-rendering and server-side '
                'rendering. Pages load fast and rank cleanly on search engines.',
              ),
            ]),
          ]),
          div(classes: 'cons-benefit-item', [
            div(classes: 'benefit-heading', [
              span(classes: 'benefit-icon', [Icon('compass', size: 1.15.rem)]),
              h3([.text('Direct Creator Guidance')]),
            ]),
            p([
              .text(
                'Work directly with me, the author of the framework, to get tailored guidance on '
                'best practices, performance optimizations, and rendering strategies.',
              ),
            ]),
          ]),
        ]),
      ]),

      // Methodology / Collaboration Ways (unboxed flowing sections)
      div(classes: 'cons-section', [
        div(classes: 'cons-section-header', [
          span(classes: 'caption text-gradient', [.text('Flexible Collaboration')]),
          h2([.text('How I Can Help')]),
          p([
            .text(
              'I offer flexible consulting across three core areas—shaped around your team’s codebase, workflow, and timeline.',
            ),
          ]),
        ]),
        div(classes: 'cons-areas-flow', [
          div(classes: 'cons-area-row', [
            div(classes: 'area-copy', [
              span(classes: 'area-tag', [.text('Migrations')]),
              h3([.text('Flutter-to-Web & Legacy Migrations')]),
              p([
                .text(
                  'Move slow Flutter Web sites or legacy JavaScript apps onto clean HTML & CSS with Jaspr. Start '
                  'incrementally or with a low-risk proof of concept while keeping your shared Dart logic intact.',
                ),
              ]),
            ]),
            AreaVisualPreview.migrations(),
          ]),
          div(classes: 'cons-area-row', [
            div(classes: 'area-copy', [
              span(classes: 'area-tag', [.text('Reviews')]),
              h3([.text('Architecture & Performance Reviews')]),
              p([
                .text(
                  'A focused review of your web architecture, bundle size, loading speed, and SEO setup—giving your team '
                  'a prioritized action plan and concrete code recommendations.',
                ),
              ]),
            ]),
            AreaVisualPreview.reviews(),
          ]),
          div(classes: 'cons-area-row', [
            div(classes: 'area-copy', [
              span(classes: 'area-tag', [.text('Hands-On & Advisory')]),
              h3([.text('Custom Engineering & Team Onboarding')]),
              p([
                .text(
                  'Whether you’re launching a full-stack Dart web app and backend or ramping engineers up on an existing '
                  'Jaspr repo, I pair with your team on real PRs and run tailored workshops.',
                ),
              ]),
            ]),
            AreaVisualPreview.engineering(),
          ]),
        ]),
      ]),

      // About Kilian (Personal Credibility Bio)
      div(classes: 'cons-section cons-bio-section', [
        div(classes: 'cons-bio-card', [
          div(classes: 'bio-header', [
            div([
              span(classes: 'caption text-gradient', [.text('About Me')]),
              h2([.text('Hi, I’m Kilian Schulte')]),
              p(classes: 'bio-role', [.text('Creator of Jaspr • Web & Flutter Engineer')]),
            ]),
            div(classes: 'bio-links', [
              a(
                href: 'https://schultek.dev',
                target: .blank,
                attributes: {'rel': 'noopener noreferrer'},
                classes: 'bio-link-pill',
                [
                  Icon('globe', size: 0.9.rem),
                  span([.text('schultek.dev')]),
                  Icon('external-link', size: 0.78.rem),
                ],
              ),
            ]),
          ]),
          p(classes: 'bio-story', [
            .text(
              'I’m a Munich-based Web and Flutter engineer with over 8 years of experience building production '
              'applications across startups, consultancies, and enterprises. Over the past 4+ years I created and '
              'maintained Jaspr to bring fast, maintainable web development to the Dart ecosystem, alongside maintaining '
              'open-source Dart & Flutter packages and speaking at community conferences.',
            ),
          ]),
          div(classes: 'bio-meta-pills', [
            span(classes: 'bio-meta-pill', [
              Icon('code', size: 0.88.rem),
              span([.text('8+ Years Web & Flutter')]),
            ]),
            span(classes: 'bio-meta-pill', [
              Icon('custom-jaspr', size: 0.88.rem),
              span([.text('Jaspr Creator (4+ Years)')]),
            ]),
            a(
              href: 'https://pub.dev/publishers/schultek.dev/packages',
              target: .blank,
              attributes: {'rel': 'noopener noreferrer'},
              classes: 'bio-meta-pill',
              [
                Icon('layers', size: 0.88.rem),
                span([.text('Package Maintainer')]),
                Icon('external-link', size: 0.74.rem),
              ],
            ),
            span(classes: 'bio-meta-pill', [
              Icon('sparkles', size: 0.88.rem),
              span([.text('Conference Speaker')]),
            ]),
          ]),
        ]),
      ]),

      // Simple Contact Me Card
      div(id: 'get-in-touch', classes: 'cons-contact-section', [
        GradientBorder(
          radius: 18,
          fixed: true,
          child: div(classes: 'cons-contact-inner', [
            span(classes: 'caption2 text-gradient', [.text('LET’S TALK')]),
            h2([.text('Tell Me What You’re Building')]),
            p(classes: 'contact-intro', [
              .text(
                'Send me a quick message about your project or questions, and we’ll figure out how I can best help.',
              ),
            ]),
            ConsultingInquiry(),
            div(classes: 'contact-assurances', [
              span(classes: 'assurance-item', [
                Icon('clock', size: 0.88.rem),
                span([.text('Replies in 1–2 business days')]),
              ]),
              span(classes: 'assurance-item', [
                Icon('globe', size: 0.88.rem),
                span([.text('Munich (CET) • Remote worldwide')]),
              ]),
            ]),
          ]),
        ),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.consulting-page', [
      css('&').styles(
        position: .relative(),
        display: .flex,
        flexDirection: .column,
        alignItems: .center,
        padding: .only(top: 8.5.rem, bottom: 9.rem),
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
      css('.cons-hero', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          alignItems: .center,
          textAlign: .center,
          maxWidth: 54.rem,
          padding: .symmetric(horizontal: contentPadding, vertical: 3.5.rem),
          margin: .only(bottom: 5.5.rem),
          boxSizing: .borderBox,
        ),
        css('h1').styles(
          fontSize: 3.3.rem,
          fontWeight: .w800,
          lineHeight: 1.15.em,
          margin: .only(top: 0.6.rem, bottom: 1.5.rem),
          raw: {'text-wrap': 'balance'},
        ),
        css('.cons-subtitle').styles(
          fontSize: 1.2.rem,
          color: textDark,
          lineHeight: 1.65.em,
          padding: .symmetric(vertical: 0.5.rem),
          margin: .only(bottom: 2.5.rem),
          raw: {'text-wrap': 'balance'},
        ),
        css('.cons-hero-actions').styles(
          display: .flex,
          flexWrap: .wrap,
          gap: .all(1.rem),
          justifyContent: .center,
        ),
      ]),
      // Ecosystem Proof Bar
      css('.cons-proof-bar', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          alignItems: .center,
          padding: .symmetric(vertical: 1.8.rem, horizontal: contentPadding),
          margin: .only(bottom: 8.rem),
          border: .symmetric(
            vertical: .new(color: borderColor, width: 1.px),
          ),
          width: 100.percent,
          boxSizing: .borderBox,
          backgroundColor: surfaceLow,
        ),
        css('.proof-label').styles(
          fontSize: 0.8.rem,
          color: textDim,
          textTransform: .upperCase,
          letterSpacing: 0.08.em,
          fontWeight: .w600,
          margin: .only(top: .zero, bottom: 1.1.rem),
          textAlign: .center,
        ),
        css('.proof-links').styles(
          display: .flex,
          flexWrap: .wrap,
          gap: .all(0.85.rem),
          justifyContent: .center,
          alignItems: .center,
        ),
        css('.proof-pill', [
          css('&').styles(
            display: .inlineFlex,
            alignItems: .center,
            gap: .column(0.4.rem),
            padding: .symmetric(horizontal: 1.1.rem, vertical: 0.45.rem),
            radius: .circular(20.px),
            backgroundColor: surface,
            border: .all(color: borderColor, width: 1.px),
            fontSize: 0.92.rem,
            fontWeight: .w600,
            color: textBlack,
            textDecoration: .none,
            transition: Transition('border-color', duration: 180.ms),
          ),
          css('&:hover').styles(
            border: .all(color: primaryMid, width: 1.px),
            color: primaryMid,
          ),
        ]),
      ]),
      // Shared Section Wrapper
      css('.cons-section', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          alignItems: .center,
          maxWidth: maxContentWidth,
          padding: .symmetric(horizontal: contentPadding),
          margin: .only(bottom: 9.5.rem),
          boxSizing: .borderBox,
          width: 100.percent,
        ),
      ]),
      css('.cons-section-header', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          alignItems: .center,
          textAlign: .center,
          maxWidth: 44.rem,
          margin: .only(bottom: 3.75.rem),
        ),
        css('h2').styles(
          fontSize: 2.3.rem,
          fontWeight: .w700,
          margin: .only(top: 0.4.rem, bottom: 0.65.rem),
          raw: {'text-wrap': 'balance'},
        ),
        css('p').styles(
          fontSize: 1.06.rem,
          color: textDim,
          lineHeight: 1.55.em,
          margin: .zero,
          raw: {'text-wrap': 'balance'},
        ),
      ]),
      // Benefits 3-col Clean Text Sections
      css('.cons-benefits-grid', [
        css('&').styles(
          display: .grid,
          width: 100.percent,
          gap: .all(2.5.rem),
          raw: {'grid-template-columns': 'repeat(3, minmax(0, 1fr))'},
        ),
      ]),
      css('.cons-benefit-item', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          padding: .only(top: 1.4.rem),
          border: .only(
            top: .new(color: borderColor2, width: 1.px),
          ),
          boxSizing: .borderBox,
        ),
        css('.benefit-heading').styles(
          display: .flex,
          alignItems: .center,
          gap: .column(0.6.rem),
          margin: .only(bottom: 0.75.rem),
        ),
        css('.benefit-icon').styles(
          display: .inlineFlex,
          alignItems: .center,
          justifyContent: .center,
          color: primaryMid,
          flex: .shrink(0),
        ),
        css('h3').styles(
          fontSize: 1.18.rem,
          fontWeight: .w700,
          color: textBlack,
          margin: .zero,
        ),
        css('p').styles(
          fontSize: 0.98.rem,
          color: textDark,
          lineHeight: 1.65.em,
          margin: .zero,
        ),
      ]),
      // Flowing Collaboration Sections (unboxed)
      css('.cons-areas-flow', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          width: 100.percent,
          gap: .row(3.5.rem),
        ),
      ]),
      css('.cons-area-row', [
        css('&').styles(
          display: .grid,
          alignItems: .center,
          gap: .all(3.rem),
          padding: .only(top: 2.5.rem),
          border: .only(
            top: .new(color: borderColor, width: 1.px),
          ),
          raw: {'grid-template-columns': 'repeat(2, minmax(0, 1fr))'},
        ),
        css('&:first-child').styles(
          padding: .only(top: .zero),
          border: .none,
        ),
        css('.area-copy', [
          css('&').styles(
            display: .flex,
            flexDirection: .column,
            alignItems: .start,
            minWidth: .zero,
          ),
          css('.area-tag').styles(
            padding: .symmetric(horizontal: 0.65.rem, vertical: 0.25.rem),
            radius: .circular(12.px),
            fontSize: 0.75.rem,
            fontWeight: .w600,
            color: primaryMidLow,
            backgroundColor: primaryFaded,
            border: .all(color: borderColor, width: 1.px),
            margin: .only(bottom: 0.85.rem),
          ),
          css('h3').styles(
            fontSize: 1.45.rem,
            fontWeight: .w700,
            color: textBlack,
            margin: .only(top: .zero, bottom: 0.65.rem),
          ),
          css('p').styles(
            fontSize: 1.02.rem,
            color: textDark,
            lineHeight: 1.65.em,
            margin: .zero,
          ),
        ]),
      ]),
      // About Kilian Bio Section
      css('.cons-bio-section', [
        css('.cons-bio-card').styles(
          display: .flex,
          flexDirection: .column,
          width: 100.percent,
          gap: .row(1.35.rem),
          padding: .all(2.5.rem),
          radius: .circular(16.px),
          backgroundColor: surfaceLowest,
          border: .all(color: borderColor, width: 1.px),
          boxSizing: .borderBox,
        ),
        css('.bio-header', [
          css('&').styles(
            display: .flex,
            alignItems: .start,
            justifyContent: .spaceBetween,
            flexWrap: .wrap,
            gap: .all(1.rem),
          ),
          css('h2').styles(
            fontSize: 2.rem,
            fontWeight: .w800,
            color: textBlack,
            margin: .only(top: 0.45.rem, bottom: 0.3.rem),
          ),
          css('.bio-role').styles(
            fontSize: 0.96.rem,
            fontWeight: .w600,
            color: primaryMidLow,
            margin: .zero,
          ),
        ]),
        css('.bio-links').styles(
          display: .flex,
          flexWrap: .wrap,
          gap: .all(0.65.rem),
        ),
        css('.bio-link-pill', [
          css('&').styles(
            display: .inlineFlex,
            alignItems: .center,
            gap: .column(0.45.rem),
            padding: .symmetric(horizontal: 0.85.rem, vertical: 0.45.rem),
            radius: .circular(8.px),
            backgroundColor: surface,
            border: .all(color: borderColor2, width: 1.px),
            color: textBlack,
            fontSize: 0.84.rem,
            fontWeight: .w500,
            textDecoration: .none,
            transition: Transition.combine([
              Transition('border-color', duration: 150.ms),
              Transition('color', duration: 150.ms),
            ]),
          ),
          css('&:hover').styles(
            border: .all(color: primaryMid, width: 1.px),
            color: primaryMid,
          ),
        ]),
        css('.bio-story').styles(
          maxWidth: 48.rem,
          fontSize: 1.02.rem,
          color: textDark,
          lineHeight: 1.65.em,
          margin: .zero,
        ),
        css('.bio-meta-pills').styles(
          display: .flex,
          flexWrap: .wrap,
          gap: .all(0.65.rem),
          padding: .only(top: 0.35.rem),
        ),
        css('.bio-meta-pill', [
          css('&').styles(
            display: .inlineFlex,
            alignItems: .center,
            gap: .column(0.45.rem),
            padding: .symmetric(horizontal: 0.85.rem, vertical: 0.4.rem),
            radius: .circular(20.px),
            backgroundColor: surface,
            border: .all(color: borderColor, width: 1.px),
            fontSize: 0.84.rem,
            fontWeight: .w500,
            color: textDark,
            textDecoration: .none,
            transition: Transition.combine([
              Transition('border-color', duration: 150.ms),
              Transition('color', duration: 150.ms),
            ]),
          ),
        ]),
        css('a.bio-meta-pill:hover').styles(
          border: .all(color: primaryMid, width: 1.px),
          color: primaryMid,
        ),
      ]),
      // Simple Contact Me Card
      css('.cons-contact-section', [
        css('&').styles(
          width: 100.percent,
          maxWidth: maxContentWidth,
          padding: .symmetric(horizontal: contentPadding),
          boxSizing: .borderBox,
          raw: {'scroll-margin-top': '5rem'},
        ),
        css('.cons-contact-inner').styles(
          display: .flex,
          flexDirection: .column,
          alignItems: .center,
          textAlign: .center,
          padding: .symmetric(horizontal: 2.5.rem, vertical: 3.25.rem),
          backgroundColor: surface,
          radius: .circular(18.px),
        ),
        css('h2').styles(
          fontSize: 2.2.rem,
          fontWeight: .w800,
          margin: .only(top: 0.5.rem, bottom: 0.8.rem),
          raw: {'text-wrap': 'balance'},
        ),
        css('.contact-intro').styles(
          maxWidth: 38.rem,
          fontSize: 1.05.rem,
          color: textDark,
          lineHeight: 1.65.em,
          margin: .only(top: .zero, bottom: 2.rem),
          raw: {'text-wrap': 'balance'},
        ),
        css('.contact-assurances', [
          css('&').styles(
            display: .flex,
            flexWrap: .wrap,
            justifyContent: .center,
            gap: .all(1.rem),
            margin: .only(top: 1.75.rem),
          ),
          css('.assurance-item').styles(
            display: .inlineFlex,
            alignItems: .center,
            gap: .column(0.4.rem),
            fontSize: 0.84.rem,
            color: textDim,
            fontWeight: .w500,
          ),
        ]),
      ]),
    ]),
    css.media(.screen(maxWidth: 960.px), [
      css('.consulting-page .cons-section .cons-benefits-grid').styles(
        raw: {'grid-template-columns': '1fr'},
      ),
    ]),
    css.media(.screen(maxWidth: 820.px), [
      css('.consulting-page .cons-bio-section').styles(
        maxWidth: 100.percent,
        padding: .zero,
      ),
      css('.consulting-page .cons-bio-section .cons-bio-card').styles(
        padding: .symmetric(horizontal: 1.75.rem, vertical: 2.25.rem),
        radius: .circular(.zero),
        raw: {'border-left': '0', 'border-right': '0'},
      ),
      css('.consulting-page .cons-contact-section').styles(
        maxWidth: 100.percent,
        padding: .zero,
      ),
      css('.consulting-page .cons-contact-section .gradient-border').styles(display: .none),
      css('.consulting-page .cons-contact-section .cons-contact-inner').styles(
        alignItems: .start,
        textAlign: .start,
        padding: .symmetric(horizontal: 1.75.rem, vertical: 2.25.rem),
        radius: .circular(.zero),
        border: .all(color: borderColor, width: 1.px),
        raw: {'border-left': '0', 'border-right': '0'},
      ),
      css('.consulting-page .cons-contact-section h2').styles(
        raw: {'text-wrap': 'wrap'},
      ),
      css('.consulting-page .cons-contact-section .contact-intro').styles(
        textAlign: .start,
        raw: {'text-wrap': 'wrap'},
      ),
      css('.consulting-page .cons-contact-section .contact-assurances').styles(
        justifyContent: .start,
      ),
    ]),
    css.media(.screen(maxWidth: 750.px), [
      css('.consulting-page .cons-hero h1').styles(fontSize: 2.25.rem),
      css('.consulting-page .cons-hero .cons-subtitle').styles(fontSize: 1.05.rem),
      css('.consulting-page .cons-section .cons-section-header h2').styles(fontSize: 1.75.rem),
      css('.consulting-page .cons-hero').styles(margin: .only(bottom: 3.5.rem)),
      css('.consulting-page .cons-proof-bar').styles(margin: .only(bottom: 5.rem)),
      css('.consulting-page .cons-section').styles(margin: .only(bottom: 5.5.rem)),
      css('.consulting-page .cons-section .cons-areas-flow .cons-area-row').styles(
        raw: {'grid-template-columns': '1fr'},
        gap: .all(1.5.rem),
      ),
      css('.consulting-page .cons-contact-section h2').styles(fontSize: 1.65.rem),
    ]),
  ];
}
