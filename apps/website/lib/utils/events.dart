import 'package:jaspr/jaspr.dart';
import 'package:universal_web/js_interop.dart';

@JS('plausible')
external void _plausible(String event);

void captureEasterEgg() {
  if (!kIsWeb) return;
  _plausible('easter_egg');
}
