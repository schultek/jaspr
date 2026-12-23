/// The entrypoint for the **server** environment.
///
/// The [main] method will only be executed on the server during pre-rendering.
/// To run code on the client, check the `main.client.dart` file.
library;

import 'dart:io';{{#flutter}}

import 'package:jaspr/dom.dart';{{/flutter}}
// Server-specific Jaspr import.
import 'package:jaspr/server.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';

// Imports the [App] component.
import 'app.dart';

// This file is generated automatically by Jaspr, do not remove or edit.
import 'main.server.options.dart';

/// Initializes the custom shelf server.
///
/// The main() function will be called again during development when hot-reloading.
/// Custom backend implementations must take care of properly managing open http servers
/// and other resources that might be re-created when hot-reloading.
void main() async {
  Jaspr.initializeApp(
    options: defaultServerOptions,
  );

  var router = Router();

  // Route your api requests to your own endpoint.
  router.mount('/api', (request) {
    return Response.ok('Hello Api');
  });

  // Use [serveApp] instead of [runApp] to get a shelf handler you can mount.
  router.mount(
    '/',
    serveApp((request, render) {
      // Optionally do something with `request`
      print('Request uri is ${request.requestedUri} (${request.url})');
      // Return a server-rendered response by calling `render()` with your root component.
      // Global `@css` styles (such as `lib/constants/theme.dart`) are automatically linked in `<head>`,
      // and you can also pass `head:`, `meta:`, or `styles:` to [Document] for custom tags.
      return render(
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
    }),
  );

  var handler = const Pipeline() //
      .addMiddleware(logRequests())
      .addHandler(router.call);

  // Object to resolve async locking of reloads.
  var reloadLock = activeReloadLock = Object();

  var port = int.parse(Platform.environment['PORT'] ?? '8080');
  var server = await shelf_io.serve(handler, InternetAddress.anyIPv4, port, shared: true);

  // If the reload lock changed, another reload happened and we should abort.
  if (reloadLock != activeReloadLock) {
    server.close();
    return;
  }

  // Else we can safely update the active server.
  activeServer?.close();
  activeServer = server;

  print('Serving at http://${server.address.host}:${server.port}');
}

/// Keeps track of the currently running http server.
HttpServer? activeServer;

/// Keeps track of the last created reload lock.
/// This is needed to track reloads which might happen in quick succession.
Object? activeReloadLock;
