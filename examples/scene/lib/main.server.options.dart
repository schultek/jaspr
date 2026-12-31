// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/server.dart';
import 'package:scene_example/components/model_scene.dart' as _model_scene;
import 'package:scene_example/components/shapes_scene.dart' as _shapes_scene;
import 'package:scene_example/components/showcase.dart' as _showcase;

/// Default [ServerOptions] for use with your Jaspr project.
///
/// Use this to initialize Jaspr **before** calling [runApp].
///
/// Example:
/// ```dart
/// import 'main.server.options.dart';
///
/// void main() {
///   Jaspr.initializeApp(
///     options: defaultServerOptions,
///   );
///
///   runApp(...);
/// }
/// ```
ServerOptions get defaultServerOptions => ServerOptions(
  clientId: 'main.client.dart.js',
  clients: {
    _model_scene.ModelScene: ClientTarget<_model_scene.ModelScene>(
      'model_scene',
    ),
    _shapes_scene.ShapesScene: ClientTarget<_shapes_scene.ShapesScene>(
      'shapes_scene',
    ),
    _showcase.Showcase: ClientTarget<_showcase.Showcase>('showcase'),
  },
  styles: () => [..._showcase.Showcase.styles],
);
