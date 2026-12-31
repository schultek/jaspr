import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:build/build.dart';
import 'package:glob/glob.dart';
import 'package:path/path.dart' as p;

import 'bundle.dart';

/// The directory below the site's root that the assets are written to.
///
/// This has to match `SceneEngine.defaultAssetBase`, which can't be used here
/// since its library also imports the engine.
const String sceneAssetsDirectory = 'scene';

/// Builds the engine's shaders, along with the scenes and materials in `assets/`.
class SceneAssetsBuilder implements Builder {
  /// Creates a builder with the given options.
  const SceneAssetsBuilder({
    this.webGpu = false,
    this.fetchCompiler = true,
    this.scenes = const [],
    this.textures = const [],
  });

  /// Creates a builder from the options in `build.yaml`.
  factory SceneAssetsBuilder.fromOptions(BuilderOptions options) {
    const known = {'webgpu', 'fetch_impellerc', 'scenes', 'textures'};
    final config = options.config;
    final unknown = config.keys.where((key) => !known.contains(key));
    if (unknown.isNotEmpty) {
      throw ArgumentError(
        'Unknown options for the jaspr_scene:scene_assets builder: ${unknown.join(', ')}. '
        'The supported options are ${known.join(', ')}.',
      );
    }
    return SceneAssetsBuilder(
      webGpu: config['webgpu'] as bool? ?? false,
      fetchCompiler: config['fetch_impellerc'] as bool? ?? true,
      scenes: [...?(config['scenes'] as List<Object?>?)?.cast<String>()],
      textures: [...?(config['textures'] as List<Object?>?)?.cast<String>()],
    );
  }

  /// Whether to also build the shaders for WebGPU.
  final bool webGpu;

  /// Whether to download the shader compiler if there is no Flutter SDK.
  final bool fetchCompiler;

  /// Files outside of `assets/` to build as scenes.
  final List<String> scenes;

  /// Images to compress for the GPU.
  final List<String> textures;

  @override
  Map<String, List<String>> get buildExtensions => const {
    r'$package$': ['web/scene.assets.bundle'],
  };

  @override
  FutureOr<void> build(BuildStep buildStep) async {
    // The engine reads these files itself, so tell build_runner about them for it to build
    // again when one changes. This includes the textures and buffers that a model refers to.
    await for (final id in buildStep.findAssets(Glob('assets/**'))) {
      await buildStep.digest(id);
    }
    for (final path in [...scenes, ...textures]) {
      await buildStep.digest(AssetId(buildStep.inputId.package, path));
    }

    final output = Directory(p.join('.dart_tool', 'jaspr_scene', 'assets')).absolute;
    if (output.existsSync()) output.deleteSync(recursive: true);
    output.createSync(recursive: true);

    log.info('Building the 3D assets. The first time, this can take several minutes.');
    await _runAssetBuild(output);

    final files = {
      for (final file in output.listSync(recursive: true).whereType<File>())
        p.url.joinAll(p.split(p.relative(file.path, from: output.path))): file.readAsBytesSync(),
    };
    await buildStep.writeAsBytes(buildStep.allowedOutputs.single, packBundle(files));
  }

  /// Runs the engine's asset build in a Dart process of its own.
  ///
  /// It looks up its shader sources by their package, which doesn't work
  /// in here since build_runner compiles builders to machine code.
  Future<void> _runAssetBuild(Directory output) async {
    final process = await Process.start(_dartExecutable, [
      'run',
      'jaspr_scene:build_assets',
      '--output=${output.path}',
      if (webGpu) '--webgpu',
      if (!fetchCompiler) '--no-fetch-impellerc',
      for (final scene in scenes) '--scene=$scene',
      for (final texture in textures) '--texture=$texture',
    ]);
    final lines = <String>[];
    Future<void> collect(Stream<List<int>> stream) {
      return stream.transform(const Utf8Decoder(allowMalformed: true)).transform(const LineSplitter()).forEach((line) {
        lines.add(line);
        log.fine(line);
      });
    }

    final (exitCode, _, _) = await (process.exitCode, collect(process.stdout), collect(process.stderr)).wait;
    if (exitCode != 0) {
      throw StateError('Building the 3D assets failed:\n${lines.join('\n')}');
    }
  }

  /// The `dart` command next to the runtime that executes this builder.
  static String get _dartExecutable {
    final name = Platform.isWindows ? 'dart.exe' : 'dart';
    final sibling = File(p.join(p.dirname(Platform.resolvedExecutable), name));
    return sibling.existsSync() ? sibling.path : name;
  }
}

/// Writes the files in the bundle of a [SceneAssetsBuilder] to the web output.
class SceneAssetsExtractor implements PostProcessBuilder {
  /// Creates an extractor.
  const SceneAssetsExtractor();

  @override
  Iterable<String> get inputExtensions => const ['.assets.bundle'];

  @override
  Future<void> build(PostProcessBuildStep buildStep) async {
    final input = buildStep.inputId;
    for (final MapEntry(key: path, value: bytes) in unpackBundle(await buildStep.readInputAsBytes()).entries) {
      final id = AssetId(input.package, p.url.join(p.url.dirname(input.path), sceneAssetsDirectory, path));
      await buildStep.writeAsBytes(id, bytes);
    }
    buildStep.deletePrimaryInput();
  }
}
