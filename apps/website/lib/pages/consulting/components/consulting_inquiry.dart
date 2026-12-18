import 'dart:async';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import '../../../components/icon.dart';
import '../../../constants/theme.dart';

@client
class ConsultingInquiry extends StatefulComponent {
  const ConsultingInquiry({super.key});

  @override
  State<ConsultingInquiry> createState() => _ConsultingInquiryState();

  @css
  static List<StyleRule> get styles => [
    css('.inquiry-actions', [
      css('&').styles(
        display: .flex,
        flexDirection: .column,
        gap: .row(0.8.rem),
        alignItems: .center,
      ),
      css('.inquiry-submit', [
        css('&').styles(
          display: .inlineFlex,
          alignItems: .center,
          justifyContent: .center,
          gap: .column(0.5.rem),
          padding: .symmetric(horizontal: 1.35.rem, vertical: 0.85.rem),
          radius: .circular(8.px),
          backgroundColor: primaryMid,
          color: Colors.white,
          fontSize: 0.96.rem,
          fontWeight: .w600,
          textDecoration: .none,
          cursor: .pointer,
          transition: Transition('background-color', duration: 200.ms),
        ),
        css('&:hover').styles(backgroundColor: primaryMidLow),
        css('&:focus-visible').styles(
          outline: .new(color: primaryLight, style: .solid, width: OutlineWidth(2.px), offset: 2.px),
        ),
      ]),
      css('.inquiry-copy', [
        css('&').styles(
          display: .inlineFlex,
          alignItems: .center,
          gap: .column(0.8.rem),
          padding: .symmetric(horizontal: 0.25.rem, vertical: 0.15.rem),
          border: .unset,
          radius: .circular(4.px),
          backgroundColor: Colors.transparent,
          color: textDim,
          fontSize: 0.86.rem,
          fontWeight: .w500,
          cursor: .pointer,
          transition: Transition('color', duration: 150.ms),
        ),
        css('&:hover').styles(
          color: primaryMid,
        ),
        css('&.copied').styles(
          color: Colors.forestGreen,
        ),
        css('&:focus-visible').styles(
          outline: .new(color: primaryMid, style: .solid, width: OutlineWidth(2.px), offset: 2.px),
        ),
      ]),
    ]),
    css.media(.screen(maxWidth: 820.px), [
      css('.inquiry-actions').styles(alignItems: .start),
    ]),
  ];
}

class _ConsultingInquiryState extends State<ConsultingInquiry> {
  static const _email = 'kilian@schultek.dev';
  static final _mailtoUrl = 'mailto:$_email?subject=${Uri.encodeComponent('Jaspr Consulting Inquiry')}';

  bool _copiedEmail = false;

  void _copyEmail() {
    if (!kIsWeb) return;
    web.window.navigator.clipboard.writeText(_email);
    setState(() {
      _copiedEmail = true;
    });
    Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _copiedEmail = false;
        });
      }
    });
  }

  @override
  Component build(BuildContext context) {
    return div(classes: 'inquiry-actions', [
      a(href: _mailtoUrl, classes: 'inquiry-submit', [
        span([.text('Email Me')]),
        Icon('send', size: 1.rem),
      ]),
      button(
        type: .button,
        classes: 'inquiry-copy${_copiedEmail ? ' copied' : ''}',
        attributes: {'aria-label': 'Copy email address $_email'},
        onClick: _copyEmail,
        [
          span(classes: 'mono', [.text(_email)]),
          Icon(_copiedEmail ? 'check' : 'copy', size: 0.85.rem),
        ],
      ),
    ]);
  }
}
