import 'package:jaspr/jaspr.dart';
import 'package:scene3d/scene.dart' show Scene;

import 'engine/platform_stub.dart' if (dart.library.js_interop) 'engine/platform_web.dart' as platform;

/// Sets up the 3D engine that all scenes on a page share.
///
/// A `SceneView` does this by itself. Use this class to change where the engine
/// loads its assets from, or to create engine objects outside of a view.
abstract final class SceneEngine {
  /// The directory the builder of this package writes the engine's assets to, relative to the site's root.
  static const String defaultAssetBase = 'scene/';

  static String _assetBase = defaultAssetBase;
  static Future<void>? _initialized;

  /// The URL that the engine loads its shaders and built assets from.
  ///
  /// A relative URL resolves against the base URL of the document.
  /// It can only be changed before the engine is initialized.
  static String get assetBase => _assetBase;
  static set assetBase(String value) {
    if (_initialized != null) {
      throw StateError('SceneEngine.assetBase must be set before the engine is initialized.');
    }
    _assetBase = value.endsWith('/') ? value : '$value/';
  }

  /// Whether the engine has loaded, so that scenes, geometries and textures can be created.
  ///
  /// This is always false on the server.
  static bool get isReady => kIsWeb && Scene.isReadyToRender;

  /// Loads the engine and its core shaders.
  ///
  /// Calls share a single load. After a failed load, the next call tries again.
  /// Throws an [UnsupportedError] on the server.
  static Future<void> ensureInitialized() {
    if (!kIsWeb) {
      throw UnsupportedError('The 3D engine is only available in the browser.');
    }
    return _initialized ??= _initialize();
  }

  static Future<void> _initialize() async {
    try {
      platform.installHost(_assetBase);
      await Scene.initializeStaticResources();
    } catch (_) {
      _initialized = null;
      rethrow;
    }
  }
}
