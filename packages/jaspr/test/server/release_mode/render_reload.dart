import 'dart:convert';

import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';

Future<void> main() async {
  Jaspr.initializeApp();
  final result = await renderComponent(
    p([.text('Hello')]),
    request: Request('GET', Uri.http('localhost', '/'), headers: {'X-Jaspr-Reload': 'true'}),
  );
  print(jsonEncode({'body': utf8.decode(result.body), 'vary': result.headers['vary']}));
}
