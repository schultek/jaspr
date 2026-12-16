import 'package:highlight/highlight.dart' show Node, Result, highlight;
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../constants/theme.dart';
import 'theme.dart';

class CodeBlock extends StatelessComponent {
  const CodeBlock({
    required this.source,
    this.selectable = false,
    this.language = 'dart',
    this.scroll = true,
    this.lineClasses = const {},
    super.key,
  });

  final String source;
  final bool selectable;
  final String language;
  final bool scroll;
  final Map<int, String> lineClasses;

  @override
  Component build(BuildContext context) {
    final indent = this.source.indexOf(this.source.trimLeft());
    var source = this.source;

    if (indent > 0) {
      final lines = source.split('\n');
      final indentStr = ' ' * indent;

      source = lines.map((l) => l.startsWith(indentStr) ? l.substring(indent) : l).join('\n');
    }

    final result = _highlightSource(source.trim(), language);
    final lines = result.toLines();

    return div(classes: 'code-block', [
      pre([
        code(classes: 'language-$language ${scroll ? 'scroll' : ''}', [
          span(classes: 'lines ${selectable ? 'selectable' : ''}', [
            for (var i = 0; i < lines.length; i++) ...[
              span(classes: 'line ${lineClasses[i] ?? ''}', [
                span(classes: 'line-number', [.text('${i + 1}')]),
                span([RawText(lines[i])]),
                RawText('&nbsp;'),
              ]),
              br(),
            ],
          ]),
        ]),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.code-block', [
      css('&').styles(display: .flex),
      css('pre', [
        css('&').styles(
          position: .relative(),
          width: .zero,
          padding: .only(left: 3.em),
          margin: .zero,
          flex: .grow(1),
        ),
        css('&::before').styles(
          content: '',
          display: .block,
          position: .absolute(left: .zero),
          width: 3.em,
          height: 100.percent,
          backgroundColor: surfaceLow,
        ),
        css('code', [
          css('&')
              .styles(
                display: .inlineBlock,
                width: 100.percent,
                padding: .only(top: 0.5.em, bottom: 0.5.em, right: 0.5.em),
                boxSizing: .borderBox,
                overflow: .only(x: .hidden),
                textAlign: .start,
                backgroundColor: surfaceLowest,
              )
              .combine(jasprTheme['root']!),
          css('&.scroll').styles(
            overflow: .only(x: .scroll),
            raw: {'scrollbar-width': 'none'},
          ),
        ]),
        css('.lines', [
          css('&').styles(display: .inlineBlock, minWidth: 100.percent),
          css('.line', [
            css('&').styles(
              display: .inlineBlock,
              width: 100.percent,
              padding: .only(left: .5.em),
            ),
            css('.line-number').styles(
              display: .inlineBlock,
              position: .absolute(left: .zero),
              width: 3.em,
              padding: .only(right: 0.6.em),
              boxSizing: .borderBox,
              opacity: 0.5,
              color: textBlack,
              textAlign: .right,
            ),
          ]),
          css('&.selectable .line:hover', [
            css('&').styles(backgroundColor: hoverOverlayColor),
            css('.line-number').styles(opacity: 1, backgroundColor: hoverOverlayColor),
          ]),
        ]),
        for (final e in jasprTheme.entries) css('code span.hljs-${e.key}').combine(e.value),
      ]),
    ]),
  ];
}

extension on Result {
  List<String> toLines() {
    return _splitNodes(nodes!).map((n) => Result(nodes: n).toHtml()).toList();
  }

  static List<List<Node>> _splitNodes(List<Node> nodes) {
    final lines = <List<Node>>[[]];
    for (final node in nodes) {
      if (node.value != null) {
        final parts = node.value!.split('\n');
        if (parts.first.isNotEmpty) {
          lines.last.add(Node(className: node.className, value: parts.first, noPrefix: node.noPrefix));
        }
        for (final part in parts.skip(1)) {
          lines.add(part.isEmpty ? [] : [Node(className: node.className, value: part, noPrefix: node.noPrefix)]);
        }
      } else if (node.children != null) {
        final childLines = _splitNodes(node.children!);
        Node wrap(List<Node> ch) =>
            Node(className: node.className, children: ch, noPrefix: node.noPrefix);
        if (childLines.first.isNotEmpty) {
          lines.last.add(wrap(childLines.first));
        }
        for (final cl in childLines.skip(1)) {
          lines.add(cl.isEmpty ? [] : [wrap(cl)]);
        }
      }
    }
    return lines;
  }
}

Result _highlightSource(String source, String language) {
  if (language != 'markdown' && language != 'md') {
    return highlight.parse(source, language: language);
  }

  final nodes = <Node>[];
  var body = source;

  final frontmatterMatch = RegExp(r'^---\n([\s\S]*?)\n---(?:\n|$)').firstMatch(body);
  if (frontmatterMatch != null) {
    nodes.add(Node(className: 'meta', value: '---\n'));
    nodes.addAll(highlight.parse(frontmatterMatch.group(1)!, language: 'yaml').nodes ?? const []);
    final hasTrailingNewline = frontmatterMatch.group(0)!.endsWith('\n');
    nodes.add(Node(className: 'meta', value: hasTrailingNewline ? '\n---\n' : '\n---'));
    body = body.substring(frontmatterMatch.end);
  }

  final fenceRegex = RegExp(r'^```([^\n`]*)\n([\s\S]*?)\n```[ \t]*(?=\n|$)', multiLine: true);
  var offset = 0;
  for (final match in fenceRegex.allMatches(body)) {
    if (match.start > offset) {
      nodes.addAll(highlight.parse(body.substring(offset, match.start), language: 'markdown').nodes ?? const []);
    }
    final lang = match.group(1)!.trim();
    final code = match.group(2)!;
    nodes.add(Node(className: 'meta', value: '```${match.group(1)!}\n'));
    nodes.addAll(highlight.parse(code, language: lang.isEmpty ? 'plaintext' : lang).nodes ?? const []);
    nodes.add(Node(className: 'meta', value: '\n```'));
    offset = match.end;
  }
  if (offset < body.length) {
    nodes.addAll(highlight.parse(body.substring(offset), language: 'markdown').nodes ?? const []);
  }

  return Result(nodes: nodes);
}
