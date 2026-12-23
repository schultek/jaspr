import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../../../components/icon.dart';
import '../../../constants/theme.dart';

class AreaVisualPreview extends StatelessComponent {
  const AreaVisualPreview.migrations({super.key}) : kind = 'migrations';
  const AreaVisualPreview.reviews({super.key}) : kind = 'reviews';
  const AreaVisualPreview.engineering({super.key}) : kind = 'engineering';

  final String kind;

  @override
  Component build(BuildContext context) {
    return div(
      classes: 'area-visual',
      attributes: {'aria-hidden': 'true'},
      [
        switch (kind) {
          'migrations' => _buildMigrations(),
          'reviews' => _buildReviews(),
          _ => _buildEngineering(),
        },
      ],
    );
  }

  Component _buildMigrations() {
    return div(classes: 'av-row', [
      div(classes: 'av-mini-frame av-muted', [
        span(classes: 'av-frame-label mono', [.text('Canvas / Legacy SPA')]),
        div(classes: 'av-skeleton-block', []),
      ]),
      span(classes: 'av-arrow', [.text('→')]),
      div(classes: 'av-mini-frame av-accent', [
        div(classes: 'av-frame-head', [
          span(classes: 'av-frame-label mono av-label-accent', [.text('HTML + CSS')]),
          span(classes: 'av-status-pill', [.text('Fast & SEO ✓')]),
        ]),
        div(classes: 'av-lines', [
          div(classes: 'av-line av-line-w80', []),
          div(classes: 'av-line av-line-w60', []),
        ]),
      ]),
    ]);
  }

  Component _buildReviews() {
    return div(classes: 'av-tree', [
      div(classes: 'av-tree-row', [
        span(classes: 'av-node-name', [.text('Architecture, Speed & SEO Audit')]),
        span(classes: 'av-tag-muted mono', [.text('Action Plan')]),
      ]),
      div(classes: 'av-tree-row av-tree-indent av-tree-accent', [
        span(classes: 'av-node-name av-label-accent', [.text('Faster Loads, Smaller Bundles & Clean Code')]),
        span(classes: 'av-status-pill', [.text('PRs Ready ✓')]),
      ]),
    ]);
  }

  Component _buildEngineering() {
    return div(classes: 'av-stack-row', [
      div(classes: 'av-stack-node', [
        Icon('git-branch', size: 0.95.rem),
        span([.text('Production PRs')]),
      ]),
      span(classes: 'av-arrow', [.text('+')]),
      div(classes: 'av-stack-node av-stack-node-accent', [
        Icon('dart', size: 0.95.rem),
        span([.text('Shared Dart')]),
      ]),
      span(classes: 'av-arrow', [.text('+')]),
      div(classes: 'av-stack-node', [
        Icon('sparkles', size: 0.95.rem),
        span([.text('Workshops')]),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.area-visual', [
      css('&').styles(
        display: .flex,
        alignItems: .center,
        justifyContent: .center,
        height: 8.5.rem,
        padding: .all(1.rem),
        margin: .only(bottom: 1.25.rem),
        radius: .circular(10.px),
        border: .all(color: borderColor, width: 1.px),
        backgroundColor: surfaceLowest,
        boxSizing: .borderBox,
        overflow: .hidden,
      ),
      css('.av-row').styles(
        display: .flex,
        alignItems: .center,
        justifyContent: .center,
        gap: .column(0.65.rem),
        width: 100.percent,
      ),
      css('.av-arrow').styles(
        color: primaryMid,
        fontWeight: .w700,
        fontSize: 0.95.rem,
        flex: .shrink(0),
      ),
      css('.av-mini-frame', [
        css('&').styles(
          display: .flex,
          flexDirection: .column,
          gap: .row(0.45.rem),
          padding: .all(0.7.rem),
          radius: .circular(8.px),
          border: .all(color: borderColor, width: 1.px),
          backgroundColor: surfaceLow,
          flex: .grow(1),
          minWidth: .zero,
          boxSizing: .borderBox,
        ),
        css('&.av-muted').styles(opacity: 0.75),
        css('&.av-accent').styles(
          border: .all(color: primaryMid, width: 1.px),
          backgroundColor: primaryFaded,
        ),
      ]),
      css('.av-frame-head').styles(
        display: .flex,
        alignItems: .center,
        justifyContent: .spaceBetween,
        gap: .column(0.35.rem),
      ),
      css('.av-frame-label').styles(
        fontSize: 0.7.rem,
        fontWeight: .w600,
        color: textDim,
      ),
      css('.av-label-accent').styles(color: primaryMid),
      css('.av-status-pill').styles(
        padding: .symmetric(horizontal: 0.4.rem, vertical: 0.1.rem),
        radius: .circular(6.px),
        backgroundColor: primaryMid,
        color: Colors.white,
        fontSize: 0.65.rem,
        fontWeight: .w700,
        flex: .shrink(0),
      ),
      css('.av-skeleton-block').styles(
        height: 2.2.rem,
        radius: .circular(5.px),
        backgroundColor: borderColor2,
        opacity: 0.5,
      ),
      css('.av-lines').styles(
        display: .flex,
        flexDirection: .column,
        gap: .row(0.35.rem),
      ),
      css('.av-line').styles(
        height: 0.42.rem,
        radius: .circular(4.px),
        backgroundColor: primaryMid,
        opacity: 0.35,
      ),
      css('.av-line-w100').styles(width: 100.percent),
      css('.av-line-w80').styles(width: 80.percent),
      css('.av-line-w70').styles(width: 70.percent),
      css('.av-line-w60').styles(width: 60.percent),
      css('.av-tree').styles(
        display: .flex,
        flexDirection: .column,
        gap: .row(0.55.rem),
        width: 100.percent,
      ),
      css('.av-tree-row').styles(
        display: .flex,
        alignItems: .center,
        justifyContent: .spaceBetween,
        padding: .symmetric(horizontal: 0.85.rem, vertical: 0.55.rem),
        radius: .circular(8.px),
        border: .all(color: borderColor, width: 1.px),
        backgroundColor: surfaceLow,
        gap: .column(0.5.rem),
      ),
      css('.av-tree-indent').styles(
        margin: .only(left: 1.25.rem),
      ),
      css('.av-tree-accent').styles(
        border: .all(color: primaryMid, width: 1.px),
        backgroundColor: primaryFaded,
      ),
      css('.av-node-name').styles(
        fontSize: 0.8.rem,
        fontWeight: .w600,
        color: textBlack,
        overflow: .hidden,
        textOverflow: .ellipsis,
        whiteSpace: .noWrap,
      ),
      css('.av-tag-muted').styles(
        fontSize: 0.68.rem,
        color: textDim,
        flex: .shrink(0),
      ),
      css('.av-stack-row').styles(
        display: .flex,
        alignItems: .center,
        justifyContent: .center,
        flexWrap: .wrap,
        gap: .all(0.45.rem),
        width: 100.percent,
      ),
      css('.av-stack-node', [
        css('&').styles(
          display: .inlineFlex,
          alignItems: .center,
          gap: .column(0.35.rem),
          padding: .symmetric(horizontal: 0.65.rem, vertical: 0.45.rem),
          radius: .circular(8.px),
          border: .all(color: borderColor, width: 1.px),
          backgroundColor: surfaceLow,
          fontSize: 0.76.rem,
          fontWeight: .w600,
          color: textBlack,
        ),
        css('&.av-stack-node-accent').styles(
          border: .all(color: primaryMid, width: 1.px),
          backgroundColor: primaryFaded,
        ),
      ]),
    ]),
  ];
}
