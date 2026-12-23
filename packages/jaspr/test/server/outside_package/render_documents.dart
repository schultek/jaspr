import 'dart:convert';

import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';

/// Renders a plain and a template [Document] and prints the results as JSON.
///
/// `server_handler_test.dart` runs this from a folder with no `pubspec.yaml`,
/// so there is no project directory to load files from.
Future<void> main() async {
  Jaspr.initializeApp();

  final document = await renderComponent(Document(body: p([.text('Hello')])));

  Object? templateError;
  try {
    await renderComponent(Document.template(child: p([.text('Hello')])));
  } catch (e) {
    templateError = e;
  }

  print(
    jsonEncode({
      'document': utf8.decode(document.body),
      'templateError': templateError?.toString(),
    }),
  );
}
