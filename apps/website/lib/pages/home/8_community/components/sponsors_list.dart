import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';

class SponsorsList extends AsyncStatelessComponent {
  const SponsorsList({super.key});

  static Future<List<Map<String, dynamic>>>? _sponsorsFuture;

  static Future<List<Map<String, dynamic>>> _fetchSponsors() async {
    try {
      final response = await http
          .get(Uri.parse('https://ghs.vercel.app/v3/sponsors/schultek'))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final sponsors = (data['sponsors'] as Map<String, dynamic>?)?['current'] as List<dynamic>?;
      return sponsors?.whereType<Map<String, dynamic>>().toList() ?? const [];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<Component> build(BuildContext context) async {
    final sponsors = await (_sponsorsFuture ??= _fetchSponsors());
    return div(classes: 'sponsors-list', [
      for (final sponsor in sponsors)
        if (sponsor['username'] is String && sponsor['avatar'] is String)
          a(
            href: "https://github.com/${sponsor['username']}",
            target: .blank,
            attributes: {'rel': 'noopener noreferrer'},
            classes: 'sponsor-avatar',
            [
              img(
                src: sponsor['avatar'] as String,
                alt: sponsor['username'] as String,
                width: 32,
                height: 32,
                attributes: {'loading': 'lazy'},
              ),
            ],
          ),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.sponsors-list', [
      css('&').styles(
        display: .flex,
        flexDirection: .row,
        flexWrap: .wrap,
        gap: .all(0.4.rem),
      ),
      css('& > *', [
        css('&').styles(
          width: 2.rem,
          height: 2.rem,
          radius: .circular(1.rem),
          overflow: .hidden,
          backgroundColor: Colors.gray,
        ),
        css('img').styles(width: 100.percent, height: 100.percent),
      ]),
    ]),
  ];
}
