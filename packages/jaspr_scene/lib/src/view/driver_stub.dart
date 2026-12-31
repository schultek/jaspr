import 'package:universal_web/web.dart' as web;

import 'driver.dart';

SceneCanvas createSceneCanvas(web.HTMLCanvasElement canvas) =>
    throw UnsupportedError('Scenes only render in a browser.');

void Function() observeVisibility(web.Element element, void Function(bool visible) onChange) =>
    throw UnsupportedError('Scenes only render in a browser.');

(bool, void Function()) observeReducedMotion(void Function(bool value) onChange) =>
    throw UnsupportedError('Scenes only render in a browser.');
