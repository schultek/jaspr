@TestOn('vm')
library;

import 'dart:io';

import 'package:build/build.dart';
import 'package:build_test/build_test.dart';
import 'package:jaspr_scene/builder.dart';
import 'package:jaspr_scene/scene.dart';
import 'package:jaspr_scene/src/builder/bundle.dart';
import 'package:jaspr_scene/src/builder/scene_assets_builder.dart';
import 'package:test/test.dart';

void main() {
  test('a bundle keeps its files', () {
    final files = {
      'scene_assets.json': [1, 2, 3],
      'nested/empty.bin': <int>[],
      'nested/ünïcode.bin': List.generate(1000, (i) => i % 256),
    };
    expect(unpackBundle(packBundle(files)), files);
    expect(unpackBundle(packBundle({})), isEmpty);
  });

  test('reads its options', () {
    final builder = buildSceneAssets(
      const BuilderOptions({
        'webgpu': true,
        'fetch_impellerc': false,
        'scenes': ['models/a.glb'],
      }),
    ) as SceneAssetsBuilder;
    expect(builder.webGpu, isTrue);
    expect(builder.fetchCompiler, isFalse);
    expect(builder.scenes, ['models/a.glb']);
  });

  test('rejects unknown options', () {
    expect(
      () => buildSceneAssets(const BuilderOptions({'web_gpu': true})),
      throwsA(isArgumentError.having((e) => e.message, 'message', contains('web_gpu'))),
    );
  });

  test('build.yaml matches the builder', () {
    expect(const SceneAssetsBuilder().buildExtensions, {
      r'$package$': ['web/scene.assets.bundle'],
    });
    final yaml = File('build.yaml').readAsStringSync();
    expect(yaml, contains('web/scene.assets.bundle'));
  });

  test('the engine looks for the assets where the builder writes them', () {
    expect(SceneEngine.defaultAssetBase, '$sceneAssetsDirectory/');
  });

  test('the extractor writes the files and drops the bundle', () async {
    final input = AssetId('app', 'web/scene.assets.bundle');
    final readerWriter = TestReaderWriter(rootPackage: 'app')
      ..testing.writeBytes(
        input,
        packBundle({
          'a/b.bin': [1, 2],
        }),
      );
    final written = <AssetId>[];
    var deleted = false;
    await const SceneAssetsExtractor().build(
      _PostProcessStep(input, readerWriter, written.add, () => deleted = true),
    );
    expect(written, [AssetId('app', 'web/scene/a/b.bin')]);
    expect(deleted, isTrue);
  });
}

class _PostProcessStep implements PostProcessBuildStep {
  _PostProcessStep(this.inputId, this._reader, this._onWrite, this._onDelete);

  @override
  final AssetId inputId;
  final TestReaderWriter _reader;
  final void Function(AssetId id) _onWrite;
  final void Function() _onDelete;

  @override
  Future<List<int>> readInputAsBytes() => _reader.readAsBytes(inputId);

  @override
  Future<void> writeAsBytes(AssetId id, Object bytes) async => _onWrite(id);

  @override
  void deletePrimaryInput() => _onDelete();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
