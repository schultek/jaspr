import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../constants/theme.dart';
{{#multipage}}
// Because this page has no interactive state and is not annotated with `@client`,
// it is rendered exclusively on the server and is not compiled or hydrated on the client.{{/multipage}}
class About extends StatelessComponent {
  const About({super.key});

  @override
  Component build(BuildContext context) {
    return const section(classes: 'about', [
      ul([
        li([
          h2([.text('📖 Documentation')]),
          p([
            .text('Jaspr\'s '),
            a(href: 'https://docs.jaspr.site', [.text('official documentation')]),
            .text(' provides you with all information you need to get started.'),
          ]),
        ]),
        li([
          h2([.text('💬 Community')]),
          p([
            .text('Got stuck? Ask your question on the official '),
            a(href: 'https://discord.gg/XGXrGEk4c6', [.text('Discord server')]),
            .text(' for the Jaspr community.'),
          ]),
        ]),
        li([
          h2([.text('📦 Ecosystem')]),
          p([
            .text(
              'Get official packages and integrations for your project like jaspr_router, jaspr_content or jaspr_riverpod. Find packages built for Jaspr on pub.dev using the ',
            ),
            a(href: 'https://pub.dev/packages?q=topic%3Ajaspr', [.text('#jaspr')]),
            .text(' topic, or publish your own.'),
          ]),
        ]),
        li([
          h2([.text('🚀 Deploying')]),
          p([
            .text('Ready to ship? Learn how to '),
            a(href: 'https://docs.jaspr.site/dev/deploying', [.text('deploy your site')]),
            .text(' to any static hosting provider, Dart server, or Docker container.'),
          ]),
        ]),
        li([
          h2([.text('🤖 Agent Skills')]),
          p([
            .text('Use Jaspr\'s official '),
            a(href: 'https://docs.jaspr.site/dev/ai', [.text('agent skills')]),
            .text(' and '),
            a(href: 'https://jaspr.site/llms.txt', [.text('llms.txt')]),
            .text(' to help AI coding assistants write idiomatic Jaspr code.'),
          ]),
        ]),
        li([
          h2([.text('💙 Support Jaspr')]),
          p([
            .text('If you like Jaspr, consider starring us on '),
            a(href: 'https://github.com/schultek/jaspr', [.text('GitHub')]),
            .text(' and tell your friends.'),
          ]),
        ]),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.about', [
      css('&').styles(
        width: 100.percent,
        maxWidth: 46.rem,
      ),
      css('ul', [
        css('&').styles(
          display: .grid,
          padding: .zero,
          margin: .zero,
          gridTemplate: GridTemplate(
            columns: GridTracks([
              GridTrack.repeat(TrackRepeat(2), [GridTrack(.fr(1))]),
            ]),
          ),
          gap: .all(1.rem),
          listStyle: .none,
        ),
        css('li', [
          css('&')
              .styles(
                display: .flex,
                padding: .all(1.5.rem),
                border: .all(color: borderColor, width: 2.px),
                radius: .circular(12.px),
                shadow: cardShadow,
                transition: Transition('border-color', duration: 150.ms, curve: .ease),
                flexDirection: .column,
                gap: .all(0.5.rem),
              )
              .combine(cardBackground),
          css('&:hover').styles(
            border: .all(color: borderHoverColor, width: 2.px),
          ),
          css('h2').styles(
            margin: .zero,
            color: textBlack,
            fontSize: 1.05.rem,
            fontWeight: .w700,
          ),
          css('p').styles(
            fontSize: 0.9375.rem,
          ),
          // Smooth animated underline reveal on hover using background-size transition.
          css('a', [
            css('&').styles(
              transition: Transition('background-size', duration: 250.ms, curve: .easeInOut),
              fontWeight: .w500,
              backgroundPosition: BackgroundPosition(offsetX: .zero, offsetY: 100.percent),
              backgroundRepeat: .noRepeat,
              backgroundSize: .sides(.zero, 1.5.px),
              raw: {
                'background-image': 'linear-gradient(to right, currentColor, currentColor)',
              },
            ),
            css('&:hover').styles(
              backgroundSize: .sides(100.percent, 1.5.px),
            ),
          ]),
        ]),
      ]),
      // Collapse the 2-column grid to a single column on narrow screens.
      css.media(.all(maxWidth: 640.px), [
        css('ul').styles(
          gridTemplate: GridTemplate(
            columns: GridTracks([GridTrack(.fr(1))]),
          ),
        ),
      ]),
    ]),
  ];
}
