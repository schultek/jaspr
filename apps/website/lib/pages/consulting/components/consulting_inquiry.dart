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
        flexWrap: .wrap,
        gap: .all(0.85.rem),
        justifyContent: .center,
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
          gap: .column(0.45.rem),
          padding: .symmetric(horizontal: 1.1.rem, vertical: 0.83.rem),
          radius: .circular(8.px),
          border: .all(color: borderColor2, width: 1.px),
          backgroundColor: surfaceLowest,
          color: textBlack,
          fontSize: 0.92.rem,
          fontWeight: .w500,
          cursor: .pointer,
          transition: Transition.combine([
            Transition('border-color', duration: 150.ms),
            Transition('color', duration: 150.ms),
          ]),
        ),
        css('&:hover').styles(
          border: .all(color: primaryMid, width: 1.px),
          color: primaryMid,
        ),
        css('&.copied').styles(
          border: .all(color: Colors.forestGreen, width: 1.px),
          color: Colors.forestGreen,
        ),
        css('&:focus-visible').styles(
          outline: .new(color: primaryMid, style: .solid, width: OutlineWidth(2.px), offset: 2.px),
        ),
      ]),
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
        span([.text('Email $_email')]),
        Icon('send', size: 1.rem),
      ]),
      button(
        type: .button,
        classes: 'inquiry-copy${_copiedEmail ? ' copied' : ''}',
        onClick: _copyEmail,
        [
          Icon(_copiedEmail ? 'check' : 'copy', size: 0.9.rem),
          span([.text(_copiedEmail ? 'Copied!' : 'Copy email')]),
        ],
      ),
    ]);
  }
}
