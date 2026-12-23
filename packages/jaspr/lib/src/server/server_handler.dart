import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/retry.dart' as retry;
import 'package:meta/meta.dart';
import 'package:path/path.dart' as path;
import 'package:shelf/shelf.dart';
import 'package:shelf_gzip/shelf_gzip.dart';
import 'package:shelf_proxy/shelf_proxy.dart';
import 'package:shelf_static/shelf_static.dart';

import '../foundation/constants.dart';
import 'options.dart';
import 'render_functions.dart';
import 'server_app.dart';

final String? jasprProxyPort = Platform.environment['JASPR_PROXY_PORT'];
const String kDevWeb = String.fromEnvironment('jaspr.dev.web');

/// The directory that static web assets are served from.
///
/// Defaults to the `web` directory of the root project,
/// unless overridden with the `jaspr.dev.web` environment declaration.
///
/// This is `null` when no project directory can be found, for example for a kernel or
/// AOT snapshot that runs outside its package. Like a missing `web` directory, this only
/// matters once a file is actually loaded from it.
final String? webDir = kDevWeb.isNotEmpty
    ? kDevWeb
    : switch (findRootProjectDir(
        script: Platform.script,
        resolvedExecutable: Platform.resolvedExecutable,
        workingDir: Directory.current.path,
      )) {
        final projectDir? => path.join(projectDir, 'web'),
        null => null,
      };

/// Returns the root project directory of the running program,
/// or `null` if it can't be found.
@visibleForTesting
String? findRootProjectDir({required Uri script, required String resolvedExecutable, required String workingDir}) {
  // The script has no file path when it's not a file,
  // such as the data uri of a hybrid isolate spawned by `package:test`.
  final scriptPath = script.scheme.isEmpty || script.isScheme('file') ? script.toFilePath() : null;

  // When running as a compiled executable,
  // its directory is the project directory.
  final executableDir = scriptPath != null ? compiledExecutableDir(scriptPath, resolvedExecutable) : null;
  if (executableDir != null) {
    return executableDir;
  }

  // Otherwise search upwards for a `pubspec.yaml`,
  // starting from the script's directory when it has one,
  // then fall back to looking from the current working directory.
  return scriptPath != null
      ? _tryFindRootProjectDir(path.dirname(scriptPath)) ?? _tryFindRootProjectDir(workingDir)
      : _tryFindRootProjectDir(workingDir);
}

/// Returns the directory of [executablePath] if [scriptPath] shows that
/// the program runs as a compiled executable, or `null` otherwise.
@visibleForTesting
String? compiledExecutableDir(String scriptPath, String executablePath) {
  // The snapshot is appended to the executable, so the script is the executable itself.
  if (scriptPath == executablePath) {
    return path.dirname(executablePath);
  }

  // On Linux, `dart build cli` (since Dart 3.14) keeps the snapshot of `bin/<name>`
  // separately as `lib/libdartaot<name>.so` in the same bundle.
  // Bundle entry points other than the first are symlinks to it, so the names don't have to match.
  final scriptDir = path.dirname(scriptPath);
  final scriptName = path.basename(scriptPath);
  if (path.basename(scriptDir) == 'lib' &&
      scriptName.startsWith('libdartaot') &&
      scriptName.endsWith('.so') &&
      path.equals(path.dirname(scriptDir), path.dirname(path.dirname(executablePath)))) {
    return path.dirname(executablePath);
  }

  return null;
}

String? _tryFindRootProjectDir(String startingDir) {
  if (File(path.join(startingDir, 'pubspec.yaml')).existsSync()) {
    return startingDir;
  }

  final parentDir = path.dirname(startingDir);
  if (startingDir == parentDir) {
    return null;
  }

  return _tryFindRootProjectDir(parentDir);
}

Handler staticFileHandler([http.Client? client]) {
  if (jasprProxyPort != null) {
    return createProxyHandler(client);
  }
  final dir = webDir;
  if (dir != null && Directory(dir).existsSync()) {
    return createStaticHandler(dir, defaultDocument: 'index.html');
  }
  return (_) => Response.notFound('');
}

typedef SetupHandler = FutureOr<Response> Function(Request, FutureOr<Response> Function(SetupFunction setup));

Handler createHandler(
  SetupHandler handle, {
  http.Client? client,
  Handler? fileHandler,
}) {
  client ??= http.Client();
  final staticHandler = fileHandler ?? staticFileHandler(client);

  var cascade = Cascade();

  if (jasprProxyPort != null) {
    cascade = cascade.add(_sseProxyHandler(client, jasprProxyPort!));
  }

  // We skip static file handling in generate mode to always generate fresh content on the server.
  if (!kGenerateMode) {
    cascade = cascade.add(gzipMiddleware(_drainingHandler(_dropUnparsableConditional(staticHandler))));
  }

  cascade = cascade.add((request) async {
    var isAllowedPath = false;
    final segment = request.url.pathSegments.lastOrNull ?? '';
    if (!segment.contains('.')) {
      if (kDebugMode) {
        isAllowedPath = !request.url.path.startsWith(r'$dwds') && !request.url.path.startsWith(r'$jaspr');
      } else {
        isAllowedPath = true;
      }
    } else {
      final suffix = segment.split('.').last;
      if (Jaspr.allowedPathSuffixes.contains(suffix)) {
        isAllowedPath = true;
      }
    }
    if (!isAllowedPath) {
      return Response(404);
    }

    final fileLoader = proxyFileLoader(request, staticHandler);
    return handle(request, (setup) async {
      final response = await render(setup, request, fileLoader, false);
      return response.toShelf();
    });
  });

  return cascade.handler;
}

/// Drops an `If-Modified-Since` header that is not a date.
///
/// `shelf_static` reads the header through `Request.ifModifiedSince`, which
/// throws a `FormatException` on anything it cannot parse, and the request
/// then fails with a 500 — over a header the client sent. RFC 9110 says a
/// recipient must ignore an `If-Modified-Since` field value that is not a
/// valid date, so it is dropped and the file is served as if it had not been
/// there.
Handler _dropUnparsableConditional(Handler handler) {
  return (Request request) {
    try {
      request.ifModifiedSince;
    } on FormatException {
      return handler(request.change(headers: {'if-modified-since': null}));
    }
    return handler(request);
  };
}

Future<String?> Function(String) proxyFileLoader(Request req, Handler proxyHandler) {
  return (name) async {
    final indexRequest = Request(
      'GET',
      req.requestedUri.replace(path: '/$name'),
      context: req.context,
      encoding: req.encoding,
      headers: req.headers,
      protocolVersion: req.protocolVersion,
    );
    final response = await proxyHandler(indexRequest);
    if (response.statusCode == 200) {
      return response.readAsString();
    }
    await response.read().drain<void>().catchError((_) {});
    return null;
  };
}

Handler createProxyHandler(http.Client? client) {
  final c = retry.RetryClient(client ?? http.Client(), whenError: (e, _) => e is http.ClientException);
  final handler = proxyHandler('http://localhost:$jasprProxyPort/', client: c);
  return (req) async {
    try {
      return await handler(req);
    } on http.ClientException {
      return Response(503, headers: {'Retry-After': '1'});
    } on SocketException {
      return Response(503, headers: {'Retry-After': '1'});
    }
  };
}

/// Drains the response body for cascading status codes (404/405) before
/// [Cascade] drops the response, preventing connection leaks when proxying.
Handler _drainingHandler(Handler handler) {
  return (request) async {
    final response = await handler(request);
    if (response.statusCode case 404 || 405) {
      await response.read().drain<void>().catchError((_) {});
      return response.change(body: '');
    }
    return response;
  };
}

// coverage:ignore-start

Handler _sseProxyHandler(http.Client client, String webPort) {
  final serverUri = Uri.parse('http://localhost:$webPort');

  Future<Response> createSseConnection(Request req) async {
    final serverReq =
        http.StreamedRequest(req.method, serverUri.replace(path: req.url.path, query: req.requestedUri.query))
          ..followRedirects = false
          ..headers.addAll(req.headers)
          ..headers['Host'] = serverUri.authority
          ..sink.close();

    final serverResponse = await client.send(serverReq);

    req.hijack((channel) {
      final sink = utf8.encoder.startChunkedConversion(channel.sink)
        ..add(
          'HTTP/1.1 200 OK\r\n'
          'Content-Type: text/event-stream\r\n'
          'Cache-Control: no-cache\r\n'
          'Connection: keep-alive\r\n'
          'Access-Control-Allow-Credentials: true\r\n'
          'Access-Control-Allow-Origin: ${req.headers['origin']}\r\n'
          '\r\n',
        );

      StreamSubscription<void>? serverSseSub;
      StreamSubscription<void>? reqChannelSub;

      serverSseSub = utf8.decoder
          .bind(serverResponse.stream)
          .listen(
            sink.add,
            onDone: () {
              reqChannelSub?.cancel();
              sink.close();
            },
          );

      reqChannelSub = channel.stream.listen(
        (_) {
          // SSE is unidirectional.
        },
        onDone: () {
          serverSseSub?.cancel();
          sink.close();
        },
      );
    });
  }

  return (Request req) async {
    if (req.headers['accept'] == 'text/event-stream' && req.method == 'GET') {
      return await createSseConnection(req);
    }

    return Response.notFound('');
  };
}

// coverage:ignore-end
