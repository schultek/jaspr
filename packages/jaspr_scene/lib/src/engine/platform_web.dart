import 'package:scene_core/browser.dart';
import 'package:scene_core/host.dart';
import 'package:universal_web/web.dart' as web;

bool _isOwnHost = false;

/// Installs the browser as the engine's host, unless the app has already installed one.
///
/// Calling this again replaces the host of the previous call. The engine remembers the assets
/// it couldn't find for as long as it has the same host, so another attempt needs a new one.
void installHost(String assetBase) {
  if (isSceneHostInstalled && !_isOwnHost) return;
  // The document's base and not `Uri.base`, which ignores a `<base>` element and
  // would look for the assets below the current route.
  final base = Uri.parse(web.document.baseURI).resolve(assetBase);
  installBrowserHost(assets: UrlAssetSource(base: base));
  _isOwnHost = true;
}
