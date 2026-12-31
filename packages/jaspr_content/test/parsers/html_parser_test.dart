import 'package:jaspr_content/jaspr_content.dart';
import 'package:test/test.dart';

void main() {
  group('HtmlParser', () {
    test('should keep the content of scripts and styles', () {
      final nodes = HtmlParser().parsePage(
        Page(
          url: '/test',
          path: 'test.html',
          content: '<script>if (a < b && c) d();</script><style>.a > .b { color: red; }</style><p>Q&amp;A</p>',
          initialData: {},
          config: PageConfig(),
          loader: FilesystemLoader('_'),
        ),
      );

      final texts = [for (final node in nodes) (node as ElementNode).children!.single as TextNode];
      expect(texts.map((t) => t.text), ['if (a < b && c) d();', '.a > .b { color: red; }', 'Q&A']);
      expect(texts.map((t) => t.raw), [true, true, false]);
    });
  });
}
