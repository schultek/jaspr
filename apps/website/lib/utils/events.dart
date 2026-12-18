import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/js_interop.dart';

@JS('plausible')
external void _plausible(String event);

void captureEasterEgg() {
  if (!kIsWeb) return;
  _plausible('easter_egg');
}

/// Privacy-friendly Plausible Analytics head scripts shared across document layouts.
List<Component> get plausibleHeadScripts => [
  script(async: true, src: 'https://plausible.io/js/pa-zcJC5gE0gES3WkvnqzIET.js'),
  script(
    content:
        'window.plausible=window.plausible||function(){(plausible.q=plausible.q||[]).push(arguments)},plausible.init=plausible.init||function(i){plausible.o=i||{}};plausible.init()',
  ),
];
