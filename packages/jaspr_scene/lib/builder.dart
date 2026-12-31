/// Builds the assets of the 3D engine as part of `jaspr serve` and `jaspr build`.
library;

import 'package:build/build.dart';

import 'src/builder/scene_assets_builder.dart';

/// Creates the builder that builds the engine's shaders and the scenes and materials of a site.
Builder buildSceneAssets(BuilderOptions options) => SceneAssetsBuilder.fromOptions(options);

/// Creates the builder that writes the built assets to the web output.
PostProcessBuilder extractSceneAssets(BuilderOptions options) => const SceneAssetsExtractor();
