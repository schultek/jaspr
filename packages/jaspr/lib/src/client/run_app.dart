import '../framework/framework.dart';
import 'client_binding.dart';

/// Main entry point for the browser app.
///
/// Throws a [StateError] if a root component is already mounted.
/// To remount, call [ClientAppBinding.detachRootComponent] on
/// the binding returned by the first call.
ClientAppBinding runApp(Component app, {String attachTo = 'body'}) {
  final binding = ClientAppBinding.ensureInitialized();
  binding.attachRootComponent(app, attachTo: attachTo);
  return binding;
}
