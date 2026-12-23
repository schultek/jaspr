import 'dart:convert';
import 'dart:io';

void main() async {
  final output = StringBuffer(
    '// ignore_for_file: directives_ordering\n'
    '// GENERATED FILE - DO NOT MODIFY\n\n',
  );

  final packages = await Process.run(
    Platform.resolvedExecutable,
    ['run', 'melos', 'list', '--no-private', '--json'],
    workingDirectory: '../..',
    stdoutEncoding: utf8,
  );
  final jsonStartIndex = (packages.stdout as String).indexOf('[');
  final packagesJson = (jsonDecode((packages.stdout as String).substring(jsonStartIndex)) as List<Object?>)
      .cast<Map<String, Object?>>();

  String versionOf(String name) => packagesJson.firstWhere((p) => p['name'] == name)['version'] as String;

  output.writeln(
    'const jasprCliVersion = \'${versionOf('jaspr_cli')}\';\n'
    'const jasprCoreVersion = \'${versionOf('jaspr')}\';\n'
    'const jasprBuilderVersion = \'${versionOf('jaspr_builder')}\';\n'
    'const jasprContentVersion = \'${versionOf('jaspr_content')}\';\n'
    'const jasprFlutterEmbedVersion = \'${versionOf('jaspr_flutter_embed')}\';\n'
    'const jasprLintsVersion = \'${versionOf('jaspr_lints')}\';\n'
    'const jasprRouterVersion = \'${versionOf('jaspr_router')}\';',
  );

  final versionsFile = File('lib/src/version.dart');
  await versionsFile.writeAsString(output.toString());
}
