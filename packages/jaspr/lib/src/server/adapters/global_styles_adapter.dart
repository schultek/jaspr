import '../../../server.dart';
import '../../dom/styles/rules.dart' show StyleRulesRender;

final class GlobalStylesAdapter extends HeadScopeAdapter {
  @override
  bool applyHead(MarkupRenderObject head) {
    var stylesId = binding.options.stylesId;
    if (stylesId != null) {
      // Use absolute path if no base URL is set, otherwise relative to the base.
      // Only a base tag with an href sets the base URL, not one with just a target.
      final base = head.children.findWhere<MarkupRenderElement>(
        (c) => c.tag == 'base' && c.attributes?['href'] != null,
      );
      if (base == null) {
        stylesId = '/$stylesId';
      }

      head.children.insertBefore(
        head.createChildRenderElement('link')..attributes = {'rel': 'stylesheet', 'href': stylesId},
      );
      return true;
    }

    final styles = binding.options.styles?.call() ?? [];
    if (styles.isNotEmpty) {
      head.children.insertBefore(
        head.createChildRenderElement('style')
          ..children.insertBefore(head.createChildRenderText(styles.render(), true)),
      );
      return true;
    }

    return false;
  }
}
