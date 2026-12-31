import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../components/contact_form.dart';
import '../../components/gradient_border.dart';
import '../../constants/theme.dart';

class ContactPage extends StatelessComponent {
  const ContactPage({super.key});

  @override
  Component build(BuildContext context) {
    return section(classes: 'contact-page', [
      div(classes: 'contact-page-card-wrap', [
        GradientBorder(
          radius: 18,
          fixed: true,
          child: div(classes: 'contact-page-inner', [
            span(classes: 'caption2 text-gradient', [.text('GET IN TOUCH')]),
            h1([.text('Contact')]),
            p(classes: 'contact-page-intro', [
              .text('Questions about Jaspr, consulting, or sponsorships? Send me a note.'),
            ]),
            ContactForm(source: 'contact'),
          ]),
        ),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.contact-page', [
      css('&').styles(
        position: .relative(),
        display: .flex,
        flexDirection: .column,
        alignItems: .center,
        padding: .only(top: 9.5.rem, bottom: 8.rem),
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
      css('.contact-page-card-wrap', [
        css('&').styles(
          width: 100.percent,
          maxWidth: maxContentWidth,
          padding: .symmetric(horizontal: contentPadding),
          boxSizing: .borderBox,
        ),
        css('.contact-page-inner').styles(
          display: .flex,
          flexDirection: .column,
          alignItems: .center,
          textAlign: .center,
          padding: .symmetric(horizontal: 2.5.rem, vertical: 3.25.rem),
          backgroundColor: surface,
          radius: .circular(18.px),
        ),
        css('h1').styles(
          fontSize: 2.5.rem,
          fontWeight: .w800,
          margin: .only(top: 0.5.rem, bottom: 0.8.rem),
          raw: {'text-wrap': 'balance'},
        ),
        css('.contact-page-intro').styles(
          maxWidth: 38.rem,
          fontSize: 1.05.rem,
          color: textDark,
          lineHeight: 1.65.em,
          margin: .only(top: .zero, bottom: 2.rem),
          raw: {'text-wrap': 'balance'},
        ),
      ]),
    ]),
    css.media(.screen(maxWidth: 820.px), [
      css('.contact-page .contact-page-card-wrap').styles(
        maxWidth: 100.percent,
        padding: .zero,
      ),
      css('.contact-page .contact-page-card-wrap .gradient-border').styles(display: .none),
      css('.contact-page .contact-page-card-wrap .contact-page-inner').styles(
        alignItems: .start,
        textAlign: .start,
        padding: .symmetric(horizontal: 1.75.rem, vertical: 2.25.rem),
        radius: .circular(.zero),
        border: .all(color: borderColor, width: 1.px),
        raw: {'border-left': '0', 'border-right': '0'},
      ),
      css('.contact-page .contact-page-card-wrap h1').styles(
        fontSize: 2.rem,
        raw: {'text-wrap': 'wrap'},
      ),
      css('.contact-page .contact-page-card-wrap .contact-page-intro').styles(
        textAlign: .start,
        raw: {'text-wrap': 'wrap'},
      ),
    ]),
  ];
}
