@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

/// Runs `release_mode/[script].dart` with [defines] and returns its trimmed stdout.
Future<String> runProbe(String script, [List<String> defines = const []]) async {
  final result = await Process.run(Platform.resolvedExecutable, [
    ...defines,
    'run',
    'test/server/release_mode/$script.dart',
  ]);
  expect(result.exitCode, equals(0), reason: '${result.stderr}');
  return (result.stdout as String).trim();
}

void main() {
  group('kReleaseMode', () {
    test('is false without defines.', () async {
      expect(await runProbe('print_release_mode'), equals('false'));
    });

    test('is true with jaspr.flags.release.', () async {
      expect(await runProbe('print_release_mode', ['-Djaspr.flags.release=true']), equals('true'));
    });

    // Set by product builds of the Dart VM, such as `dart compile exe`.
    test('is true with dart.vm.product.', () async {
      expect(await runProbe('print_release_mode', ['-Ddart.vm.product=true']), equals('true'));
    });
  });

  test('release builds serve the full document for reload requests', () async {
    final output = await runProbe('render_reload', ['-Djaspr.flags.release=true']);
    expect(jsonDecode(output), {
      'body': '<!DOCTYPE html>\n<html><head></head><body><p>Hello</p></body></html>\n',
      'vary': null,
    });
  });
}
