/// @docImport '../foundation/binding.dart';
/// @docImport 'run_app.dart';
library;

import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:http_parser/http_parser.dart';
import 'package:shelf/shelf.dart';

import 'options.dart';
import 'server_app.dart';
import 'server_binding.dart';

/// The request a [ServerAppBinding] renders.
///
/// Jaspr creates one for each shelf request it handles.
/// A server that creates its own [ServerAppBinding] passes one in.
final class RequestLike {
  /// Creates a render request for [url] and [basePath] with a read-only,
  /// case-insensitive snapshot of [headers].
  RequestLike({
    required this.url,
    required this.basePath,
    required Map<String, List<String>> headers,
  }) : headersAll = UnmodifiableMapView(
         CaseInsensitiveMap.fromEntries(
           headers.entries
               .where((header) => header.value.isNotEmpty)
               .map((header) => MapEntry(header.key, List<String>.unmodifiable(header.value))),
         ),
       );

  RequestLike._({
    required this.url,
    required this.basePath,
    required this.headersAll,
  });

  /// Creates a render request from a shelf [Request].
  factory RequestLike.fromShelf(Request request) {
    final url = request.url.normalizePath().toString();
    // Headers are already unmodifiable in shelf, so we can skip the
    // wrapping by using the private constructor.
    return RequestLike._(
      url: url.startsWith('/') ? url : '/$url',
      basePath: request.handlerPath,
      headersAll: request.headersAll,
    );
  }

  /// The path and query relative to [basePath], starting with a slash.
  final String url;

  /// The path the app is mounted at, starting and ending with a slash.
  final String basePath;

  /// The request headers, looked up without regard to case.
  final Map<String, List<String>> headersAll;

  /// The request headers with repeated values joined by commas,
  /// or by semicolons for the `Cookie` header.
  late final Map<String, String> headers = UnmodifiableMapView(
    CaseInsensitiveMap.fromEntries([
      for (final MapEntry(:key, :value) in headersAll.entries)
        MapEntry(key, value.join(key.toLowerCase() == HttpHeaders.cookieHeader ? '; ' : ',')),
    ]),
  );
}

/// The response produced by [renderComponent].
final class ResponseLike({
  /// The HTTP status code.
  required final int statusCode,

  /// The response body in bytes.
  required final Uint8List body,

  /// The response headers with all values for each name.
  required final Map<String, List<String>> headers,
}) {
  /// Converts this render result to a shelf [Response].
  Response toShelf() => Response(statusCode, body: body, headers: headers);
}

/// Performs the rendering process and provides the created [AppBinding] to [setup].
///
/// If [Jaspr.useIsolates] is `true`, this spawns an isolate for each render.
Future<ResponseLike> render(SetupFunction setup, Request request, FileLoader loadFile, bool standalone) async {
  final renderRequest = RequestLike.fromShelf(request);

  if (!Jaspr.useIsolates) {
    final binding = ServerAppBinding(renderRequest, loadFile: loadFile, requestedUri: request.requestedUri);
    return _renderResponse(binding, setup, standalone);
  }

  final resultCompleter = Completer<ResponseLike>.sync();

  final port = ReceivePort();
  final errorPort = ReceivePort();

  final errorSub = errorPort.listen((message) {
    if (message case [final Object error, final String stack]) {
      resultCompleter.completeError(error, StackTrace.fromString(stack));
    }
  });

  final sub = port.listen((message) async {
    if (message is ResponseLike) {
      resultCompleter.complete(message);
    } else if (message is _LoadFileRequest) {
      message.sendPort.send(await loadFile(message.name));
    }
  });

  try {
    final message = _RenderMessage(setup, renderRequest, request.requestedUri, standalone, port.sendPort);
    await Isolate.spawn(_render, message, onError: errorPort.sendPort);

    return await resultCompleter.future;
  } finally {
    sub.cancel();
    errorSub.cancel();
    port.close();
    errorPort.close();
  }
}

void _render(_RenderMessage message) async {
  ReceivePort? receivePort;

  final binding = ServerAppBinding(
    message.request,
    requestedUri: message.requestedUri,
    loadFile: (name) {
      receivePort ??= ReceivePort();
      message.sendPort.send(_LoadFileRequest(name, receivePort!.sendPort));
      return receivePort!.first.then((value) => value as String?);
    },
  );
  message.sendPort.send(await _renderResponse(binding, message.setup, message.standalone));
}

/// Provides [binding] to [setup], renders it, and collects the response.
Future<ResponseLike> _renderResponse(ServerAppBinding binding, SetupFunction setup, bool standalone) async {
  setup(binding);
  final body = await binding.render(standalone: standalone);
  return ResponseLike(statusCode: binding.responseStatusCode, body: body, headers: binding.responseHeaders);
}

class _RenderMessage {
  final SetupFunction setup;
  final RequestLike request;

  /// The absolute URL of the requested page, which [request] only has relative to its base path.
  final Uri requestedUri;

  final bool standalone;
  final SendPort sendPort;

  _RenderMessage(this.setup, this.request, this.requestedUri, this.standalone, this.sendPort);
}

class _LoadFileRequest {
  final String name;
  final SendPort sendPort;

  _LoadFileRequest(this.name, this.sendPort);
}
