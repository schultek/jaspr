import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../../constants/theme.dart';
import 'components/link_card.dart';

class Features extends StatelessComponent {
  const Features({super.key});

  @override
  Component build(BuildContext context) {
    return section(id: 'features', [
      span(classes: 'caption text-gradient', [.text('Features')]),
      h2([.text('Comes with '), br(), .text('Everything You Need')]),
      div(classes: 'feature-grid', [
        LinkCard(
          icon: 'milestone',
          title: 'Routing',
          description: 'Declarative routing across static, server, and client rendering modes.',
          link: 'https://docs.jaspr.site/concepts/routing',
        ),
        LinkCard(
          icon: 'cloud-download',
          title: 'Data Fetching',
          description: 'Fetch data on the server during pre-rendering and sync data to the client.',
          link: 'https://docs.jaspr.site/concepts/data_fetching',
        ),
        LinkCard(
          icon: 'trophy',
          title: 'SEO',
          description: 'Optimize for search engines with pre-rendering and meta tags.',
          link: 'https://docs.jaspr.site/concepts/seo',
        ),
        LinkCard(
          icon: 'database',
          title: 'State Management',
          description: 'Use your favorite state management solution, like Riverpod or Provider.',
          link: 'https://docs.jaspr.site/going_further/packages#state-management-packages',
        ),
        LinkCard(
          icon: 'picture-in-picture',
          title: 'Flutter Embedding',
          description: 'Embed interactive Flutter widgets anywhere inside your Jaspr pages.',
          link: 'https://docs.jaspr.site/going_further/flutter_embedding',
        ),
        LinkCard(
          icon: 'server',
          title: 'Custom Backends',
          description: 'Pair Jaspr with any Dart backend, including Shelf, Serverpod, or Dart Frog.',
          link: 'https://docs.jaspr.site/going_further/backend',
        ),
        LinkCard(
          icon: 'palette',
          title: 'Styling',
          description: 'Write styles in Dart, integrate with Tailwind, or use any CSS-based styling solution.',
          link: 'https://docs.jaspr.site/concepts/styling',
        ),
        LinkCard(
          icon: 'test-tube',
          title: 'Testing',
          description: 'Write tests for your components and pages with Jaspr’s testing library.',
          link: 'https://docs.jaspr.site/dev/testing',
        ),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('#features', [
      css('&').styles(
        display: .flex,
        padding: .only(top: sectionPadding, bottom: .expression('calc(${sectionPadding.value} - 4rem)')),
        flexDirection: .column,
        alignItems: .center,
        textAlign: .center,
      ),
      css('.feature-grid', [
        css('&').styles(
          display: .flex,
          maxWidth: maxContentWidth,
          padding: .symmetric(horizontal: contentPadding),
          margin: .only(top: 3.rem, bottom: 4.rem),
          flexDirection: .row,
          flexWrap: .wrap,
          gap: .all(1.5.rem),
        ),
        css('& > *').styles(
          boxSizing: .borderBox,
          flex: .new(grow: 1, shrink: 0, basis: 13.rem),
        ),
      ]),
    ]),
  ];
}
