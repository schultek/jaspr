import 'dart:js_interop';
import 'dart:typed_data';

import 'package:universal_web/web.dart' as web;

Future<Uint8List> fetchBytes(String url) async {
  final uri = Uri.parse(web.document.baseURI).resolve(url);
  final response = await web.window.fetch(uri.toString().toJS).toDart;
  if (!response.ok) {
    throw StateError('Failed to load "$uri": HTTP ${response.status}.');
  }
  return (await response.arrayBuffer().toDart).toDart.asUint8List();
}
