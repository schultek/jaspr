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
  ClientScriptAdapter(this.clientId, this.documentUri);

  final String clientId;

  /// The URL of the rendered document, as requested by the browser.
  ///
  /// Script sources resolve against it, or against the URL of a `<base>` element relative to it,
  /// to find a script that already loads the entrypoint.
  final Uri documentUri;

  @override
  bool applyHead(MarkupRenderObject head) {
    if (binding.isStandalone && !binding.hasRenderAdapter<ClientComponentAdapter>()) {
      return false;
    }

    final base = findBaseWithHref(head);
    // Emit a src relative to the base URL if one is set, otherwise from the root.
    final scriptSrc = base != null ? clientId : '/$clientId';
    final baseHref = base == null ? null : Uri.tryParse(base.attributes!['href']!.trim());
    final baseUri = baseHref == null ? documentUri : documentUri.resolveUri(baseHref);
    final entrypoint = baseUri.resolve(scriptSrc);
    // Keep a script for the entrypoint that is already anywhere in the document,
    // with the author's attributes and any cache-busting query.
    var root = head;
    for (var parent = head.parent; parent != null; parent = parent.parent) {
      root = parent;
    }
    if (_loadsScript(root, entrypoint, baseUri)) return false;

    head.children.insertBefore(
      head.createChildRenderElement('script')..update(null, null, null, {'src': scriptSrc, 'defer': ''}, null),
    );

    return true;
  }
}

/// Whether [object] or one of its descendants is a script that loads [url].
///
/// A relative `src` is resolved against [baseUri], and its query is ignored.
/// Skips inert scripts, legacy `nomodule` fallbacks and scripts inside `<noscript>` or ordinary templates.
bool _loadsScript(MarkupRenderObject object, Uri url, Uri baseUri) {
  if (object is MarkupRenderText) return false;
  if (object case MarkupRenderElement(:final tag, :final attributes)) {
    if (tag.toLowerCase() == 'script' && attributes != null) {
      final scriptAttributes = {for (final entry in attributes.entries) entry.key.toLowerCase(): entry.value};
      final src = scriptAttributes['src']?.trim();
      if (src == null || src.isEmpty || !_runsJavaScript(scriptAttributes)) return false;
      final uri = Uri.tryParse(src);
      if (uri == null) return false;
      final target = baseUri.resolveUri(uri);
      return target.scheme == url.scheme && target.authority == url.authority && target.path == url.path;
    }
    if (tag == 'noscript' || (tag == 'template' && attributes?['shadowrootmode'] == null)) return false;
  }
  for (final child in object.children) {
    if (_loadsScript(child, url, baseUri)) return true;
  }
  return false;
}

/// Whether a browser with module support executes an external script with these [attributes].
bool _runsJavaScript(Map<String, String> attributes) {
  final type = attributes['type']?.toLowerCase();
  if (type == 'module') return true;
  if (attributes.containsKey('nomodule')) return false;

  // With no type, HTML falls back to the legacy language attribute.
  final language = attributes['language'];
  final mimeType = type ?? (language == null || language.isEmpty ? '' : 'text/${language.toLowerCase()}');
  return mimeType.isEmpty || _javaScriptMimeTypes.contains(mimeType.trim());
}

/// JavaScript MIME type essence matches from the
/// [MIME Sniffing Standard](https://mimesniff.spec.whatwg.org/#javascript-mime-type).
const Set<String> _javaScriptMimeTypes = {
  'application/ecmascript',
  'application/javascript',
  'application/x-ecmascript',
  'application/x-javascript',
  'text/ecmascript',
  'text/javascript',
  'text/javascript1.0',
  'text/javascript1.1',
  'text/javascript1.2',
  'text/javascript1.3',
  'text/javascript1.4',
  'text/javascript1.5',
  'text/jscript',
  'text/livescript',
  'text/x-ecmascript',
  'text/x-javascript',
};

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
