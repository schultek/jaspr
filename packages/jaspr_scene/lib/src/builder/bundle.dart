import 'dart:convert';
import 'dart:typed_data';

/// Packs [files] by their paths into a single file.
///
/// A builder has to declare its outputs up front, but the engine's assets
/// have content hashes in their names. So they pass through the build as one file.
Uint8List packBundle(Map<String, List<int>> files) {
  final header = utf8.encode(
    jsonEncode([
      for (final file in files.entries) [file.key, file.value.length],
    ]),
  );
  final length = ByteData(4)..setUint32(0, header.length);
  final builder = BytesBuilder(copy: false)
    ..add(length.buffer.asUint8List())
    ..add(header);
  files.values.forEach(builder.add);
  return builder.takeBytes();
}

/// Returns the files in a [bundle] created by [packBundle].
Map<String, Uint8List> unpackBundle(List<int> bundle) {
  final bytes = bundle is Uint8List ? bundle : Uint8List.fromList(bundle);
  final headerLength = ByteData.sublistView(bytes, 0, 4).getUint32(0);
  final header = jsonDecode(utf8.decode(Uint8List.sublistView(bytes, 4, 4 + headerLength))) as List<Object?>;
  final files = <String, Uint8List>{};
  var offset = 4 + headerLength;
  for (final entry in header) {
    final [path as String, length as int] = entry as List<Object?>;
    files[path] = Uint8List.sublistView(bytes, offset, offset + length);
    offset += length;
  }
  return files;
}
