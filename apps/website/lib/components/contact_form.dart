import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/web.dart' as web;

import '../constants/theme.dart';
import 'icon.dart';

@client
class ContactForm extends StatefulComponent {
  const ContactForm({this.source = 'consulting', super.key});

  final String source;

  @override
  State<ContactForm> createState() => _ContactFormState();

  @css
  static List<StyleRule> get styles => [
    css('.inquiry-wrapper', [
      css('&').styles(
        display: .flex,
        flexDirection: .column,
        alignItems: .center,
        width: 100.percent,
        maxWidth: 34.rem,
        gap: .row(1.25.rem),
      ),
      css('.inquiry-form', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          width: 100.percent,
          gap: .row(0.9.rem),
          textAlign: .start,
        ),
        css('.inquiry-row').styles(
          display: .grid,
          gap: .all(0.9.rem),
          raw: {'grid-template-columns': '1fr 1fr'},
        ),
        css('.inquiry-field', [
          css('&').styles(
            display: .flex,
            flexDirection: .column,
            gap: .row(0.35.rem),
          ),
          css('label').styles(
            fontSize: 0.86.rem,
            fontWeight: .w600,
            color: textBlack,
          ),
          css('input, textarea').styles(
            width: 100.percent,
            padding: .symmetric(horizontal: 0.85.rem, vertical: 0.7.rem),
            radius: .circular(8.px),
            border: .all(color: borderColor2, width: 1.px),
            backgroundColor: surfaceLowest,
            color: textBlack,
            fontSize: 0.94.rem,
            fontFamily: .inherit,
            boxSizing: .borderBox,
            transition: Transition('border-color', duration: 150.ms),
          ),
          css('textarea').styles(
            minHeight: 7.rem,
            raw: {'resize': 'vertical'},
          ),
          css('input:focus, textarea:focus').styles(
            outline: Outline(style: .none),
            border: .all(color: primaryMid, width: 1.px),
          ),
          css('input:focus-visible, textarea:focus-visible').styles(
            outline: .new(color: primaryMid, style: .solid, width: OutlineWidth(2.px), offset: 1.px),
          ),
        ]),
        css('.inquiry-honeypot').styles(
          position: .absolute(),
          width: 1.px,
          height: 1.px,
          overflow: .hidden,
          opacity: 0,
          pointerEvents: .none,
          raw: {'clip-path': 'inset(50%)'},
        ),
        css('.inquiry-privacy-note', [
          css('&').styles(
            margin: .zero,
            fontSize: 0.8.rem,
            color: textDim,
            lineHeight: 1.45.em,
          ),
          css('a').styles(
            color: textDark,
            textDecoration: TextDecoration(line: .underline),
          ),
          css('a:hover').styles(color: primaryMid),
        ]),
        css('.inquiry-error').styles(
          margin: .zero,
          fontSize: 0.86.rem,
          color: Color('#d93025'),
        ),
      ]),
      css('.inquiry-submit', [
        css('&').styles(
          display: .inlineFlex,
          alignItems: .center,
          justifyContent: .center,
          gap: .column(0.5.rem),
          alignSelf: .center,
          margin: .only(top: 0.25.rem),
          padding: .symmetric(horizontal: 1.5.rem, vertical: 0.85.rem),
          border: .unset,
          radius: .circular(8.px),
          backgroundColor: primaryMid,
          color: Colors.white,
          fontSize: 0.96.rem,
          fontWeight: .w600,
          fontFamily: .inherit,
          cursor: .pointer,
          transition: Transition('background-color', duration: 200.ms),
        ),
        css('&:hover:not(:disabled)').styles(backgroundColor: primaryMidLow),
        css('&:disabled').styles(opacity: 0.7, cursor: .notAllowed),
        css('&:focus-visible').styles(
          outline: .new(color: primaryLight, style: .solid, width: OutlineWidth(2.px), offset: 2.px),
        ),
      ]),
      css('.inquiry-status', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          alignItems: .center,
          gap: .row(0.75.rem),
          width: 100.percent,
          padding: .all(1.25.rem),
          radius: .circular(10.px),
          border: .all(color: borderColor2, width: 1.px),
          backgroundColor: surfaceLowest,
          boxSizing: .borderBox,
        ),
        css('p').styles(
          margin: .zero,
          fontSize: 0.95.rem,
          color: textBlack,
          lineHeight: 1.55.em,
        ),
        css('.inquiry-reset').styles(
          padding: .symmetric(horizontal: 0.9.rem, vertical: 0.5.rem),
          border: .all(color: borderColor2, width: 1.px),
          radius: .circular(6.px),
          backgroundColor: Colors.transparent,
          color: textDark,
          fontSize: 0.85.rem,
          fontWeight: .w500,
          fontFamily: .inherit,
          cursor: .pointer,
        ),
        css('.inquiry-reset:hover').styles(
          border: .all(color: primaryMid, width: 1.px),
          color: primaryMid,
        ),
        css('.inquiry-reset:focus-visible').styles(
          outline: .new(color: primaryMid, style: .solid, width: OutlineWidth(2.px), offset: 2.px),
        ),
      ]),
      css('.inquiry-alt', [
        css('&').styles(
          display: .flex,
          flexWrap: .wrap,
          alignItems: .center,
          justifyContent: .center,
          gap: .all(0.5.rem),
          fontSize: 0.86.rem,
          color: textDim,
        ),
        css('.inquiry-copy', [
          css('&').styles(
            display: .inlineFlex,
            alignItems: .center,
            gap: .column(0.45.rem),
            padding: .symmetric(horizontal: 0.35.rem, vertical: 0.15.rem),
            border: .unset,
            radius: .circular(4.px),
            backgroundColor: Colors.transparent,
            color: textDim,
            fontSize: 0.86.rem,
            fontWeight: .w500,
            cursor: .pointer,
            transition: Transition('color', duration: 150.ms),
          ),
          css('&:hover').styles(color: primaryMid),
          css('&.copied').styles(color: Colors.forestGreen),
          css('&:focus-visible').styles(
            outline: .new(color: primaryMid, style: .solid, width: OutlineWidth(2.px), offset: 2.px),
          ),
        ]),
      ]),
    ]),
    css.media(.screen(maxWidth: 820.px), [
      css('.inquiry-wrapper').styles(alignItems: .start),
      css('.inquiry-wrapper .inquiry-submit').styles(alignSelf: .start),
      css('.inquiry-wrapper .inquiry-status').styles(alignItems: .start, textAlign: .start),
      css('.inquiry-wrapper .inquiry-alt').styles(justifyContent: .start),
    ]),
    css.media(.screen(maxWidth: 600.px), [
      css('.inquiry-wrapper .inquiry-form .inquiry-row').styles(
        raw: {'grid-template-columns': '1fr'},
      ),
    ]),
  ];
}

class _ContactFormState extends State<ContactForm> {
  static const _email = 'kilian@schultek.dev';
  static const _formEndpoint = '/api/contact';

  String _name = '';
  String _senderEmail = '';
  String _message = '';
  String _honeypot = '';
  bool _isSubmitting = false;
  bool _submitted = false;
  String? _error;
  bool _copiedEmail = false;

  Future<void> _handleSubmit(web.Event event) async {
    event.preventDefault();
    if (!kIsWeb || _isSubmitting) return;

    final name = _name.trim();
    final email = _senderEmail.trim();
    final message = _message.trim();
    if (name.isEmpty || email.isEmpty || message.isEmpty) {
      setState(() {
        _error = 'Please fill in your name, email, and message.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      final response = await http.post(
        Uri.parse(_formEndpoint),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'name': name,
          'email': email,
          'message': message,
          'source': component.source,
          'company_fax': _honeypot,
        }),
      );
      if (!mounted) return;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        setState(() {
          _isSubmitting = false;
          _submitted = true;
          _name = '';
          _senderEmail = '';
          _message = '';
          _honeypot = '';
        });
      } else {
        setState(() {
          _isSubmitting = false;
          _error = 'Could not send message right now. Please email $_email directly.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _error = 'Could not send message right now. Please email $_email directly.';
      });
    }
  }

  void _resetForm() {
    setState(() {
      _submitted = false;
      _error = null;
    });
  }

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
    return div(classes: 'inquiry-wrapper', [
      if (_submitted)
        div(
          classes: 'inquiry-status',
          attributes: {'role': 'status', 'aria-live': 'polite'},
          [
            p([
              .text('Thanks! Your message has been sent—I’ll get back to you soon.'),
            ]),
            button(
              type: .button,
              classes: 'inquiry-reset',
              onClick: _resetForm,
              [.text('Send another message')],
            ),
          ],
        )
      else
        form(
          classes: 'inquiry-form',
          events: {'submit': _handleSubmit},
          [
            input<String>(
              type: .text,
              name: 'company_fax',
              value: _honeypot,
              classes: 'inquiry-honeypot',
              attributes: {
                'tabindex': '-1',
                'aria-hidden': 'true',
                'autocomplete': 'off',
                'data-1p-ignore': 'true',
                'data-lpignore': 'true',
                'data-bwignore': 'true',
              },
              onInput: (value) => _honeypot = value,
            ),
            div(classes: 'inquiry-row', [
              div(classes: 'inquiry-field', [
                label(htmlFor: 'contact-name', [.text('Name')]),
                input<String>(
                  id: 'contact-name',
                  type: .text,
                  name: 'name',
                  value: _name,
                  disabled: _isSubmitting,
                  attributes: {
                    'required': '',
                    'maxlength': '120',
                    'placeholder': 'Your name',
                    'autocomplete': 'name',
                  },
                  onInput: (value) => _name = value,
                ),
              ]),
              div(classes: 'inquiry-field', [
                label(htmlFor: 'contact-email', [.text('Email')]),
                input<String>(
                  id: 'contact-email',
                  type: .email,
                  name: 'email',
                  value: _senderEmail,
                  disabled: _isSubmitting,
                  attributes: {
                    'required': '',
                    'maxlength': '254',
                    'placeholder': 'you@company.com',
                    'autocomplete': 'email',
                  },
                  onInput: (value) => _senderEmail = value,
                ),
              ]),
            ]),
            div(classes: 'inquiry-field', [
              label(htmlFor: 'contact-message', [.text('Message')]),
              textarea(
                id: 'contact-message',
                name: 'message',
                rows: 4,
                required: true,
                disabled: _isSubmitting,
                attributes: {'maxlength': '5000'},
                placeholder: component.source == 'contact'
                    ? 'Write your message...'
                    : 'Tell me briefly what you are building and how I can help...',
                onInput: (value) => _message = value,
                [.text(_message)],
              ),
            ]),
            p(classes: 'inquiry-privacy-note', [
              .text('Your information is used only to reply to your inquiry. See '),
              a(
                href: '/privacy',
                target: .blank,
                attributes: {'rel': 'noopener noreferrer'},
                [.text('Privacy Policy')],
              ),
              .text('.'),
            ]),
            if (_error != null)
              p(
                classes: 'inquiry-error',
                attributes: {'role': 'alert', 'aria-live': 'assertive'},
                [.text(_error!)],
              ),
            button(
              type: .submit,
              disabled: _isSubmitting,
              classes: 'inquiry-submit',
              [
                span([.text(_isSubmitting ? 'Sending...' : 'Send Message')]),
                Icon('send', size: 1.rem),
              ],
            ),
          ],
        ),
      div(classes: 'inquiry-alt', [
        span([.text('Or email directly:')]),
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
      ]),
    ]);
  }
}
