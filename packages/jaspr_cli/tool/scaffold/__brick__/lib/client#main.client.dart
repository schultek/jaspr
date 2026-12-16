/// The entrypoint for the **client** app.
///
/// This file is compiled to JavaScript/WASM and executed on the client when loading the page.
library;

// Client-specific Jaspr import.
import 'package:jaspr/client.dart';
// Imports the [App] component.
import 'app.dart';

void main() {
  // Attaches the [App] component to the <body> of the page.
  runApp(const App());
}
