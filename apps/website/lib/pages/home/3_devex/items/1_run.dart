// ignore_for_file: file_names

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../../../components/code_window/theme.dart';
import '../../../../components/icon.dart';
import '../../../../constants/theme.dart';
import '../components/devex_box.dart';

class Run extends StatelessComponent {
  const Run({super.key});

  @override
  Component build(BuildContext context) {
    return DevexBox(
      caption: 'RUN',
      title: 'Integrated Tooling',
      description: .fragment([
        .text(
          'Create, serve and build with simple CLI commands, or get full server and client debugging support in the ',
        ),
        a(
          href: 'https://marketplace.visualstudio.com/items?itemName=schultek.jaspr-code',
          target: .blank,
          attributes: {'rel': 'noopener noreferrer'},
          [
            .text('VS Code Extension'),
          ],
        ),
        .text('.'),
      ]),
      preview: div(classes: 'run-preview', [
        div(classes: 'vscode-mock', [
          div(classes: 'vscode-topbar', [
            div(classes: 'vscode-tab', [
              Icon('dart', size: 0.85.em),
              span(classes: 'mono', [.text('counter.dart')]),
            ]),
          ]),
          div(classes: 'vscode-workspace', [
            div(classes: 'debug-widget', [
              div(classes: 'debug-toolbar', [
                _gripIcon(),
                span(classes: 'debug-btn', [_pauseIcon()]),
                span(classes: 'debug-btn', [_stepOverIcon()]),
                span(classes: 'debug-btn', [_stepIntoIcon()]),
                span(classes: 'debug-btn', [_stepOutIcon()]),
                span(classes: 'debug-btn', [_hotReloadIcon()]),
                span(classes: 'debug-btn', [_restartIcon()]),
                span(classes: 'debug-btn', [_disconnectIcon()]),
                span(classes: 'debug-divider', []),
                div(classes: 'debug-target', [
                  span([.text('Server | Jaspr')]),
                  Icon('caret-down', size: 0.75.em),
                ]),
              ]),
              div(classes: 'debug-dropdown', [
                div(classes: 'debug-option active', [
                  Icon('check', size: 0.85.em),
                  span([.text('Server | Jaspr Serve')]),
                ]),
                div(classes: 'debug-option', [
                  span(classes: 'option-spacer', []),
                  span([.text('Client | Jaspr Serve')]),
                ]),
              ]),
            ]),
            div(classes: 'vscode-editor', [
              div(classes: 'editor-row', [
                span(classes: 'editor-gutter', []),
                span(classes: 'editor-num mono', [.text('11')]),
                code([
                  span(classes: 'hljs-type', [.text('int')]),
                  .text(' count = '),
                  span(classes: 'hljs-number', [.text('0')]),
                  .text(';'),
                ]),
              ]),
              div(classes: 'editor-row', [
                span(classes: 'editor-gutter', []),
                span(classes: 'editor-num mono', [.text('12')]),
                code([.text('')]),
              ]),
              div(classes: 'editor-row', [
                span(classes: 'editor-gutter', []),
                span(classes: 'editor-num mono', [.text('13')]),
                code([
                  span(classes: 'hljs-keyword', [.text('void')]),
                  .text(' '),
                  span(classes: 'hljs-section', [.text('increment')]),
                  .text('() {'),
                ]),
              ]),
              div(classes: 'editor-row', [
                span(classes: 'editor-gutter', []),
                span(classes: 'editor-num mono', [.text('14')]),
                code([
                  .text('  '),
                  span(classes: 'hljs-name', [.text('setState')]),
                  .text('(() {'),
                ]),
              ]),
              div(classes: 'editor-row is-paused', [
                span(classes: 'editor-gutter', [
                  span(classes: 'bp-dot', []),
                ]),
                span(classes: 'editor-num mono', [.text('15')]),
                code([
                  .text('    '),
                  span(classes: 'hljs-attr', [.text('count')]),
                  .text('++;'),
                ]),
                span(classes: 'inline-debug-val mono', [.text('count: 0')]),
              ]),
              div(classes: 'editor-row', [
                span(classes: 'editor-gutter', []),
                span(classes: 'editor-num mono', [.text('16')]),
                code([.text('  });')]),
              ]),
              div(classes: 'editor-row', [
                span(classes: 'editor-gutter', []),
                span(classes: 'editor-num mono', [.text('17')]),
                code([.text('}')]),
              ]),
            ]),
          ]),
        ]),
      ]),
    );
  }

  static Component _gripIcon() => svg(
    viewBox: '0 0 16 16',
    width: 11.px,
    height: 11.px,
    attributes: {'fill': 'currentColor', 'aria-hidden': 'true'},
    styles: Styles(color: textDim, opacity: 0.65),
    [
      circle(cx: '5.5', cy: '4', r: '1', []),
      circle(cx: '9.5', cy: '4', r: '1', []),
      circle(cx: '5.5', cy: '8', r: '1', []),
      circle(cx: '9.5', cy: '8', r: '1', []),
      circle(cx: '5.5', cy: '12', r: '1', []),
      circle(cx: '9.5', cy: '12', r: '1', []),
    ],
  );

  static Component _pauseIcon() => svg(
    viewBox: '0 0 16 16',
    width: 12.px,
    height: 12.px,
    attributes: {'fill': 'currentColor', 'aria-hidden': 'true'},
    styles: Styles(color: Color('#3b82f6')),
    [
      rect(x: '4', y: '3', width: '2.5', height: '10', rx: '0.6', []),
      rect(x: '9.5', y: '3', width: '2.5', height: '10', rx: '0.6', []),
    ],
  );

  static Component _stepOverIcon() => svg(
    viewBox: '0 0 16 16',
    width: 12.px,
    height: 12.px,
    attributes: {'fill': 'none', 'aria-hidden': 'true'},
    styles: Styles(color: Color('#3b82f6')),
    [
      path(
        d: 'M3.5 9a4.5 4.5 0 0 1 8.5-1.5',
        stroke: .currentColor,
        strokeWidth: '1.5',
        attributes: {'stroke-linecap': 'round'},
        [],
      ),
      path(
        d: 'M12.5 4.5v3h-3',
        stroke: .currentColor,
        strokeWidth: '1.5',
        attributes: {'stroke-linecap': 'round', 'stroke-linejoin': 'round'},
        [],
      ),
      circle(cx: '8', cy: '12.5', r: '1.3', fill: .currentColor, []),
    ],
  );

  static Component _stepIntoIcon() => svg(
    viewBox: '0 0 16 16',
    width: 12.px,
    height: 12.px,
    attributes: {'fill': 'none', 'aria-hidden': 'true'},
    styles: Styles(color: Color('#3b82f6')),
    [
      path(
        d: 'M8 2.5v6.5M5.5 6.8 8 9.3l2.5-2.5',
        stroke: .currentColor,
        strokeWidth: '1.5',
        attributes: {'stroke-linecap': 'round', 'stroke-linejoin': 'round'},
        [],
      ),
      circle(cx: '8', cy: '12.8', r: '1.3', fill: .currentColor, []),
    ],
  );

  static Component _stepOutIcon() => svg(
    viewBox: '0 0 16 16',
    width: 12.px,
    height: 12.px,
    attributes: {'fill': 'none', 'aria-hidden': 'true'},
    styles: Styles(color: Color('#3b82f6')),
    [
      path(
        d: 'M8 9.5V3M5.5 5.2 8 2.7l2.5 2.5',
        stroke: .currentColor,
        strokeWidth: '1.5',
        attributes: {'stroke-linecap': 'round', 'stroke-linejoin': 'round'},
        [],
      ),
      circle(cx: '8', cy: '12.8', r: '1.3', fill: .currentColor, []),
    ],
  );

  static Component _hotReloadIcon() => svg(
    viewBox: '0 0 16 16',
    width: 12.px,
    height: 12.px,
    attributes: {'aria-hidden': 'true'},
    styles: Styles(color: Color('#eab308')),
    [
      polygon(points: '9.5 1.5 4 8.8 7.8 8.8 6.5 14.5 12 7.2 8.2 7.2', fill: .currentColor, []),
    ],
  );

  static Component _restartIcon() => svg(
    viewBox: '0 0 16 16',
    width: 12.px,
    height: 12.px,
    attributes: {'fill': 'none', 'aria-hidden': 'true'},
    styles: Styles(color: Color('#22c55e')),
    [
      path(
        d: 'M12.5 8a4.5 4.5 0 1 1-1.35-3.2',
        stroke: .currentColor,
        strokeWidth: '1.5',
        attributes: {'stroke-linecap': 'round'},
        [],
      ),
      path(
        d: 'M12.5 2.5v2.8H9.7',
        stroke: .currentColor,
        strokeWidth: '1.5',
        attributes: {'stroke-linecap': 'round', 'stroke-linejoin': 'round'},
        [],
      ),
    ],
  );

  static Component _disconnectIcon() => svg(
    viewBox: '0 0 16 16',
    width: 12.px,
    height: 12.px,
    attributes: {'fill': 'none', 'aria-hidden': 'true'},
    styles: Styles(color: Color('#ef4444')),
    [
      path(
        d: 'M10.5 5.5 13 3M9.5 4.5l2 2-1.8 1.8a2.1 2.1 0 0 1-3 0L5.5 7.1a2.1 2.1 0 0 1 0-3l1.8-1.8zM5.5 10.5 3 13',
        stroke: .currentColor,
        strokeWidth: '1.4',
        attributes: {'stroke-linecap': 'round', 'stroke-linejoin': 'round'},
        [],
      ),
    ],
  );

  @css
  static List<StyleRule> get styles => [
    css('.run-preview', [
      css('&').styles(
        padding: .all(0.75.rem),
        height: 100.percent,
        boxSizing: .borderBox,
      ),
      css('.vscode-mock').styles(
        display: .flex,
        flexDirection: .column,
        height: 100.percent,
        backgroundColor: surfaceLowest,
        border: .all(color: borderColor, width: 1.px),
        radius: .circular(10.px),
        shadow: .new(offsetX: 2.px, offsetY: 2.px, blur: 10.px, color: shadowColor3),
        overflow: .hidden,
      ),
      css('.vscode-topbar').styles(
        display: .flex,
        alignItems: .center,
        justifyContent: .spaceBetween,
        padding: .only(right: 0.65.rem),
        backgroundColor: surface,
        border: .only(
          bottom: .solid(color: borderColor, width: 1.px),
        ),
      ),
      css('.vscode-tab', [
        css('&').styles(
          display: .inlineFlex,
          alignItems: .center,
          gap: .column(0.35.rem),
          padding: .symmetric(horizontal: 0.65.rem, vertical: 0.35.rem),
          backgroundColor: surfaceLowest,
          border: .only(
            right: .solid(color: borderColor, width: 1.px),
            top: .solid(color: primaryMid, width: 1.5.px),
          ),
          color: textBlack,
        ),
        css('.mono').styles(fontSize: 0.68.rem),
      ]),
      css('.vscode-workspace').styles(
        position: .relative(),
        flex: .grow(1),
        display: .flex,
        flexDirection: .column,
        justifyContent: .start,
      ),
      css('.debug-widget', [
        css('&').styles(
          position: .relative(),
          alignSelf: .end,
          zIndex: .new(3),
          display: .flex,
          flexDirection: .column,
          alignItems: .end,
          margin: .only(top: 0.45.rem, right: 0.55.rem, bottom: 0.25.rem),
          maxWidth: 94.percent,
        ),
        css('.debug-toolbar').styles(
          display: .inlineFlex,
          alignItems: .center,
          gap: .column(0.22.rem),
          padding: .symmetric(horizontal: 0.45.rem, vertical: 0.25.rem),
          backgroundColor: surfaceLow,
          border: .all(color: borderColor2, width: 1.px),
          radius: .circular(6.px),
          shadow: .new(offsetX: .zero, offsetY: 4.px, blur: 12.px, color: shadowColor2),
        ),
        css('.debug-btn').styles(
          display: .inlineFlex,
          alignItems: .center,
          justifyContent: .center,
          padding: .all(2.px),
          radius: .circular(3.px),
        ),
        css('.debug-divider').styles(
          width: 1.px,
          height: 0.85.rem,
          backgroundColor: borderColor2,
          margin: .symmetric(horizontal: 0.12.rem),
        ),
        css('.debug-target').styles(
          display: .inlineFlex,
          alignItems: .center,
          gap: .column(0.2.rem),
          fontSize: 0.6.rem,
          fontWeight: .w500,
          color: textBlack,
          whiteSpace: .noWrap,
        ),
        css('.debug-dropdown', [
          css('&').styles(
            position: .absolute(top: 100.percent, right: .zero),
            margin: .only(top: 0.22.rem),
            display: .flex,
            flexDirection: .column,
            padding: .all(0.22.rem),
            backgroundColor: surfaceLow,
            border: .all(color: borderColor2, width: 1.px),
            radius: .circular(6.px),
            shadow: .new(offsetX: .zero, offsetY: 6.px, blur: 16.px, color: shadowColor2),
            minWidth: 8.8.rem,
          ),
          css('.debug-option').styles(
            display: .flex,
            alignItems: .center,
            gap: .column(0.32.rem),
            padding: .symmetric(horizontal: 0.45.rem, vertical: 0.24.rem),
            radius: .circular(4.px),
            fontSize: 0.62.rem,
            fontWeight: .w500,
            color: textBlack,
            whiteSpace: .noWrap,
          ),
          css('.debug-option.active').styles(
            backgroundColor: primaryMid,
            color: Colors.white,
          ),
          css('.option-spacer').styles(width: 0.85.em),
        ]),
      ]),
      css('.vscode-editor', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          gap: .row(0.14.rem),
          padding: .only(top: .zero, bottom: 0.65.rem, left: 0.35.rem, right: 0.55.rem),
          textAlign: .start,
        ),
        css('.editor-row', [
          css('&').styles(
            display: .flex,
            alignItems: .center,
            padding: .symmetric(horizontal: 0.25.rem, vertical: 0.04.rem),
            radius: .circular(3.px),
            whiteSpace: .noWrap,
            overflow: .hidden,
          ),
          css('&.is-paused').styles(
            backgroundColor: Color('rgba(234, 179, 8, 0.14)'),
          ),
        ]),
        css('.editor-gutter').styles(
          display: .inlineFlex,
          alignItems: .center,
          justifyContent: .center,
          width: 0.75.rem,
          height: 0.75.rem,
          flex: .shrink(0),
        ),
        css('.bp-dot').styles(
          width: 8.px,
          height: 8.px,
          radius: .circular(99.px),
          backgroundColor: Color('#ef4444'),
          shadow: .new(offsetX: .zero, offsetY: .zero, blur: 4.px, color: Color('rgba(239, 68, 68, 0.55)')),
        ),
        css('.editor-num').styles(
          width: 1.2.rem,
          textAlign: .right,
          margin: .only(right: 0.55.rem),
          color: textDim,
          fontSize: 0.62.rem,
          opacity: 0.55,
          flex: .shrink(0),
        ),
        css('code').styles(
          fontSize: 0.68.rem,
          lineHeight: 1.38.em,
          color: textDark,
          whiteSpace: .pre,
        ),
        css('.inline-debug-val').styles(
          margin: .only(left: 0.5.rem),
          padding: .symmetric(horizontal: 0.32.rem, vertical: 0.04.rem),
          radius: .circular(3.px),
          backgroundColor: primaryFaded,
          color: primaryMidLow,
          fontSize: 0.58.rem,
          fontWeight: .w500,
        ),
        for (final e in jasprTheme.entries) css('code span.hljs-${e.key}').combine(e.value),
      ]),
    ]),
  ];
}
