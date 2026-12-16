/// The entrypoint for the **server** environment.
///
/// The [main] method will only be executed on the server during pre-rendering.
/// To run code on the client, check the `main.client.dart` file.
library;{{#flutter}}

import 'package:jaspr/dom.dart';{{/flutter}}
// Server-specific Jaspr import.
import 'package:jaspr/server.dart';

// Imports the [App] component.
import 'app.dart';

// This file is generated automatically by Jaspr, do not remove or edit.
import 'main.server.options.dart';

void main() {
  // Initializes the server environment with the generated default options.
  Jaspr.initializeApp(
    options: defaultServerOptions,
  );

  // Starts the app.
  //
  // [Document] renders the root document structure (<html>, <head>, and <body>).
  // Global `@css` styles (such as `lib/constants/theme.dart`) are automatically linked in `<head>`,
  // and you can also pass `head:`, `meta:`, or `styles:` here for custom document tags.
  runApp(
    const Document(
      title: '{{name}}',{{#flutter}}
      head: [
        // The generated flutter manifest and bootstrap script.
        link(rel: 'manifest', href: 'manifest.json'),
        script(src: 'flutter_bootstrap.js', async: true),
      ],{{/flutter}}
      body: App(),
    ),
  );
}
