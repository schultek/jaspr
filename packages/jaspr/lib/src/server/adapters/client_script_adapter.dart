import 'dart:io';

import '../markup_render_object.dart';
import 'client_component_adapter.dart';
import 'document_structure_helper.dart';
import 'head_scope_adapter.dart';

/// Adds the script of the client entrypoint to the document's head.
///
/// A standalone fragment only gets the script if it renders a @client component,
/// as it is otherwise embedded in a page that the fragment knows nothing about.
final class ClientScriptAdapter extends HeadScopeAdapter {
  ClientScriptAdapter(this.clientId);

  /// The path of the client entrypoint's compiled script, relative to `lib/`,
  /// such as `main.client.dart.js`.
  final String clientId;

  @override
  bool applyHead(MarkupRenderObject head) {
    if (binding.isStandalone && !binding.hasRenderAdapter<ClientComponentAdapter>()) {
      return false;
    }

    // Emit a src relative to the base URL if one is set, otherwise from the root.
    final scriptSrc = findBaseWithHref(head) != null ? clientId : '/$clientId';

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
