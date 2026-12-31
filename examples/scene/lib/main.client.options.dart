// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/client.dart';

import 'package:scene_example/components/model_scene.dart'
    deferred as _model_scene;
import 'package:scene_example/components/shapes_scene.dart'
    deferred as _shapes_scene;
import 'package:scene_example/components/showcase.dart' deferred as _showcase;

/// Default [ClientOptions] for use with your Jaspr project.
///
/// Use this to initialize Jaspr **before** calling [runApp].
///
/// Example:
/// ```dart
/// import 'main.client.options.dart';
///
/// void main() {
///   Jaspr.initializeApp(
///     options: defaultClientOptions,
///   );
///
///   runApp(...);
/// }
/// ```
ClientOptions get defaultClientOptions => ClientOptions(clients: _$clients);

// A top-level function, so hot reload picks up added or removed clients.
Map<String, ClientLoader> _$clients() => {
  'model_scene': ClientLoader(
    (p) => _model_scene.ModelScene(),
    loader: _model_scene.loadLibrary,
    libraryId: kDebugMode
        ? 'package:scene_example/components/model_scene.dart'
        : null,
  ),
  'shapes_scene': ClientLoader(
    (p) => _shapes_scene.ShapesScene(),
    loader: _shapes_scene.loadLibrary,
    libraryId: kDebugMode
        ? 'package:scene_example/components/shapes_scene.dart'
        : null,
  ),
  'showcase': ClientLoader(
    (p) => _showcase.Showcase(),
    loader: _showcase.loadLibrary,
    libraryId: kDebugMode
        ? 'package:scene_example/components/showcase.dart'
        : null,
  ),
};
