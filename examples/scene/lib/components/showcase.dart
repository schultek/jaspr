import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_scene/jaspr_scene.dart';

import '../models/stone.dart';
@Import.onWeb('../scenes/gem_scene.dart', show: [#GemScene])
import 'showcase.imports.dart';

/// A landing page section with a gem that visitors can turn and recolor.
@client
class Showcase extends StatefulComponent {
  const Showcase({super.key});

  @override
  State<Showcase> createState() => _ShowcaseState();

  @css
  static List<StyleRule> get styles => [
    css('.showcase', [
      css('&').styles(
        position: const .relative(),
        height: 100.vh,
        minHeight: 520.px,
        overflow: .hidden,
        color: Colors.white,
        raw: {
          'background-color': 'color-mix(in srgb, var(--accent) 45%, #0b0d16)',
          'background-image': 'radial-gradient(circle at 50% 45%, #0b0d1600, #06070c 62%)',
          'transition': 'background-color 1s',
        },
      ),
      css('.showcase-scene').styles(position: .absolute(), width: 100.percent, height: 100.percent),
      css('header').styles(
        position: .absolute(left: 6.vw, top: 9.vh),
        pointerEvents: .none,
      ),
      css(
        'h1',
      ).styles(margin: .zero, raw: {'font': '800 clamp(2.5rem, 7vw, 5.5rem)/1 system-ui', 'letter-spacing': '-.04em'}),
      css('p').styles(raw: {'font': '400 1.1rem/1.5 system-ui', 'max-width': '22rem', 'opacity': '.75'}),
      css('nav').styles(
        display: .flex,
        position: .absolute(left: .zero, right: .zero, bottom: 5.vh),
        flexWrap: .wrap,
        justifyContent: .center,
        gap: .all(.6.rem),
        pointerEvents: .none,
      ),
      css('button').styles(
        cursor: .pointer,
        pointerEvents: .auto,
        color: Colors.white,
        raw: {
          'font': '500 .95rem system-ui',
          'padding': '.6rem 1.1rem .6rem 2.4rem',
          'border': '1px solid #fff3',
          'border-radius': '99px',
          'background': 'radial-gradient(circle at 1.4rem 50%, var(--swatch) .5rem, #0000 .55rem), #fff1',
          'backdrop-filter': 'blur(12px)',
          'transition': 'border-color .3s, background-color .3s',
        },
      ),
      css('button.active').styles(raw: {'border-color': 'var(--swatch)', 'background-color': '#fff3'}),
    ]),
  ];
}

class _ShowcaseState extends State<Showcase> {
  Stone _stone = Stone.jasper;

  @override
  Component build(BuildContext context) {
    return section(classes: 'showcase', styles: Styles(raw: {'--accent': _stone.color}), [
      SceneView(
        classes: 'showcase-scene',
        label: 'A cut gemstone surrounded by glowing shards',
        environmentIntensity: 0.45,
        onCreated: (scene) {
          scene.postProcess.bloom
            ..enabled = true
            ..intensity = 0.1;
        },
        loadingBuilder: (_, _) => const div(classes: 'showcase-loading', []),
        builder: (context) => [GemScene(stone: _stone)],
      ),
      const header([
        h1([.text('Real 3D.'), br(), .text('Real HTML.')]),
        p([.text('A Flutter Scene world inside a server-rendered Jaspr page.')]),
      ]),
      nav(
        attributes: {'aria-label': 'Stone'},
        [
          for (final stone in Stone.values)
            button(
              classes: stone == _stone ? 'active' : null,
              styles: Styles(raw: {'--swatch': stone.color}),
              onClick: () => setState(() => _stone = stone),
              [.text(stone.label)],
            ),
        ],
      ),
    ]);
  }
}
