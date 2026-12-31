import 'dart:io';

import 'package:args/args.dart';
import 'package:scene3d/build_hooks.dart';
import 'package:scene3d/web_build.dart';

/// Builds the assets of the 3D engine for a site.
///
/// The builder of this package runs this as part of `jaspr serve` and `jaspr build`.
Future<void> main(List<String> args) async {
  final parser = ArgParser()
    ..addOption('output', help: 'The directory to write the assets to.', mandatory: true)
    ..addFlag('webgpu', negatable: false, help: 'Also build the shaders for WebGPU.')
    ..addFlag('fetch-impellerc', defaultsTo: true, help: 'Download the shader compiler if there is no Flutter SDK.')
    ..addMultiOption('scene', help: 'A file outside of assets/ to build as a scene.')
    ..addMultiOption('texture', help: 'An image to compress for the GPU.');

  final ArgResults results;
  try {
    results = parser.parse(args);
    results.option('output');
  } on ArgumentError catch (error) {
    stderr.writeln('${error.message}\n\n${parser.usage}');
    exitCode = 64;
    return;
  } on FormatException catch (error) {
    stderr.writeln('${error.message}\n\n${parser.usage}');
    exitCode = 64;
    return;
  }

  await buildWebAssets(
    output: Uri.directory(results.option('output')!),
    webGpu: results.flag('webgpu'),
    fetchImpellerc: results.flag('fetch-impellerc'),
    build: (input, output) async {
      await buildDefaultWebAssets(input, output, scenes: results.multiOption('scene'));
      final textures = results.multiOption('texture');
      if (textures.isNotEmpty) buildTextures(buildInput: input, buildOutput: output, textures: textures);
    },
  );
}
