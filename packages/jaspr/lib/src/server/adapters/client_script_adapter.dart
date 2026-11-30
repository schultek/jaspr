import 'dart:io';

import '../components/client_component_registry.dart';
import '../markup_render_object.dart';
import 'head_scope_adapter.dart';

/// Adds a deferred `<script>` that loads the
/// client bundle at [clientId] to the document's `<head>`.
///
/// The script is skipped if a standalone render has no `@client` components to hydrate.
final class ClientScriptAdapter extends HeadScopeAdapter {
  ClientScriptAdapter(this.clientId, this.registry);

  /// The path of the compiled client entrypoint, such as `main.client.dart.js`.
  ///
  /// It's resolved against the page's `<base>` if there is one, otherwise against the site root.
  final String clientId;

  /// The registry of the `@client` components in the rendered output.
  ///
  /// Standalone renders include the script only if it registered any.
  final ClientComponentRegistryElement registry;

  @override
  void apply(MarkupRenderObject root) {
    // A standalone render has no document to load the script in,
    // so only add it when the output has client components to hydrate.
    if (binding.isStandalone && registry.clientElements.isEmpty) return;
    super.apply(root);
  }

  @override
  bool applyHead(MarkupRenderObject head) {
    // Use absolute path if no base URL is set, otherwise relative to the base.
    // Only a base tag with an href sets the base URL, not one with just a target.
    final String scriptSrc;
    if (head.children.findWhere<MarkupRenderElement>((c) => c.tag == 'base' && c.attributes?['href'] != null) != null) {
      scriptSrc = clientId;
    } else {
      scriptSrc = '/$clientId';
    }

    head.children.insertBefore(
      head.createChildRenderElement('script')..update(null, null, null, {'src': scriptSrc, 'defer': ''}, null),
    );

    return true;
  }
}

final class NoClientScriptAdapter extends HeadScopeAdapter {
  static bool _didOutputWarning = false;

  @override
  bool applyHead(MarkupRenderObject head) {
    final script = head.children.findWhere<MarkupRenderElement>(
      (c) => c.tag == 'script' && c.attributes?['src']?.endsWith('.client.dart.js') == true,
    );

    if (script != null) {
      _didOutputWarning = false;
      return false;
    }

    if (_didOutputWarning) {
      return false;
    }

    stdout.writeln(
      '[WARNING] Could not find a respective \'.client.dart\' file for the current server entrypoint, and no client '
      'script was specified\nin the document\'s <head>. This may lead to missing client-side functionality. To fix '
      'this, either:\n'
      '  - ensure that a \'.client.dart\' file with the same name as the \'.server.dart\' entrypoint exists, or\n'
      '  - add a `script(src: \'<filename>.client.dart.js\', defer: true)` to `Document(head: [...])` manually.',
    );
    _didOutputWarning = true;

    return false;
  }
}
