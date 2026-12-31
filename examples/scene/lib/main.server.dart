import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';
import 'package:jaspr_router/jaspr_router.dart';

import 'components/model_scene.dart';
import 'components/shapes_scene.dart';
import 'components/showcase.dart';
import 'main.server.options.dart';

void main() {
  Jaspr.initializeApp(options: defaultServerOptions);

  runApp(
    Document(
      title: 'Jaspr Scene',
      styles: [
        css('body').styles(
          margin: .zero,
          fontFamily: const .list([FontFamily('system-ui'), FontFamilies.sansSerif]),
        ),
        css('.page').styles(
          maxWidth: 800.px,
          padding: .all(1.rem),
          margin: .symmetric(horizontal: .auto),
        ),
        css('.scene').styles(
          height: 420.px,
          radius: .circular(12.px),
          overflow: .hidden,
          backgroundColor: const Color('#dfe5ec'),
        ),
        css('.loading').styles(
          display: .flex,
          position: .absolute(top: .zero, left: .zero, right: .zero, bottom: .zero),
          justifyContent: .center,
          alignItems: .center,
        ),
        css('.label').styles(
          padding: .symmetric(vertical: 2.px, horizontal: 8.px),
          radius: .circular(6.px),
          color: Colors.white,
          backgroundColor: const Color('#000a'),
        ),
      ],
      body: Router(
        routes: [
          Route(path: '/', builder: (context, state) => const Showcase()),
          Route(
            path: '/shapes',
            builder: (context, state) => const div(classes: 'page', [
              h1([.text('Shapes')]),
              p([.text('Drag to orbit, scroll to zoom, and click a sphere to change its color.')]),
              ShapesScene(),
              p([
                a(href: '/models/cube', [.text('Models')]),
              ]),
            ]),
          ),
          Route(
            path: '/models/cube',
            builder: (context, state) => const div(classes: 'page', [
              h1([.text('Models')]),
              p([.text('The left cube is a .glb file, and the right one was converted ahead of time.')]),
              ModelScene(),
              p([
                a(href: '/shapes', [.text('Shapes')]),
              ]),
            ]),
          ),
        ],
      ),
    ),
  );
}
