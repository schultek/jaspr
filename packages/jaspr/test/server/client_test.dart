@TestOn('vm')
library;

import 'dart:convert';

import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';
import 'package:jaspr_test/server_test.dart';

class App1 extends StatelessComponent {
  @override
  Component build(BuildContext context) {
    return div(attributes: {'data-app': '1'}, []);
  }
}

class App2 extends StatelessComponent {
  const App2({this.count, this.label});

  final int? count;
  final String? label;

  @override
  Component build(BuildContext context) {
    return div(attributes: {'data-app': '2'}, []);
  }
}

class App3 extends StatefulComponent {
  const App3();

  @override
  State<App3> createState() => _App3State();
}

class _App3State extends State<App3> with SyncStateMixin<App3, Map<String, Object?>> {
  int count = 3;

  @override
  Map<String, Object?> getState() {
    return {'count': count};
  }

  @override
  void updateState(Map<String, Object?> value) {
    count = value['count'] as int;
  }

  @override
  Component build(BuildContext context) {
    return div(attributes: {'data-app': '3'}, []);
  }
}

class App4 extends StatefulComponent {
  const App4();

  @override
  State<App4> createState() => _App4State();
}

class _App4State extends State<App4> with SyncStateMixin<App4, Map<String, Object?>>, PreloadStateMixin {
  String label = 'hello';

  @override
  Future<void> preloadState() async {
    await Future<void>.delayed(Duration(milliseconds: 10));
    label = 'world';
  }

  @override
  Map<String, Object?> getState() {
    return {'label': label};
  }

  @override
  void updateState(Map<String, Object?> value) {
    label = value['label'] as String;
  }

  @override
  Component build(BuildContext context) {
    return div(attributes: {'data-app': '4'}, []);
  }
}

class AppWithServerComponent extends StatelessComponent {
  const AppWithServerComponent({required this.child});

  final Component child;

  @override
  Component build(BuildContext context) {
    return div(attributes: {'data-app': 'with-child'}, [child]);
  }
}

class AppWithMultipleServerComponents extends StatelessComponent {
  const AppWithMultipleServerComponents({required this.child1, required this.child2});

  final Component child1;
  final Component child2;

  @override
  Component build(BuildContext context) {
    return div(attributes: {'data-app': 'with-multiple'}, [child1, child2]);
  }
}

class ModelWithComponent {
  const ModelWithComponent(this.child);

  final Component child;

  Map<String, dynamic> toRaw() => {'child': child};
}

class AppWithCustomModel extends StatelessComponent {
  const AppWithCustomModel({required this.model});

  final ModelWithComponent model;

  @override
  Component build(BuildContext context) {
    return div(attributes: {'data-app': 'with-model'}, [model.child]);
  }
}

class AppWithApplyAndServerComponent extends StatelessComponent {
  const AppWithApplyAndServerComponent({required this.child});

  final Component child;

  @override
  Component build(BuildContext context) {
    return div(
      attributes: {'data-app': 'with-apply-and-child'},
      [
        Component.apply(
          target: const ApplyTarget.descendantWith(tag: 'span'),
          classes: 'client-applied',
          child: child,
        ),
      ],
    );
  }
}

/// The `src` of each script in the document of [response] that matches [selector].
Iterable<String?> _scriptSources(DocumentResponse response, [String selector = 'script']) =>
    response.document!.querySelectorAll(selector).map((element) => element.attributes['src']);

void main() {
  group('with a client entrypoint', () {
    setUp(() => Jaspr.initializeApp(options: ServerOptions(clientId: 'main.client.dart.js')));

    testServer('adds the client script without @client components', (tester) async {
      tester.pumpComponent(p([.text('No clients')]));

      final response = await tester.request('/');

      expect(_scriptSources(response), ['/main.client.dart.js']);
    });

    testServer('adds the client script after the head elements of a document', (tester) async {
      tester.pumpComponent(Document(title: 'Page', body: div([text('Content')])));

      final response = await tester.request('/');

      expect(
        response.body,
        '<!DOCTYPE html>\n'
        '<html>\n'
        '  <head>\n'
        '    <base href="/"/>\n'
        '    <meta charset="utf-8"/>\n'
        '    <!--\$-->\n'
        '    <title>Page</title>\n'
        '    <meta name="viewport" content="width=device-width, initial-scale=1.0"/>\n'
        '    <!--/-->\n'
        '    <script src="main.client.dart.js" defer></script>\n'
        '  </head>\n'
        '  <body><div>Content</div></body>\n'
        '</html>\n',
      );
    });

    testServer('keeps an explicit client script and its attributes', (tester) async {
      tester.pumpComponent(
        Document(
          base: null,
          head: [
            .element(tag: 'base', attributes: {'target': '_self'}),
            .element(tag: 'base', attributes: {'href': '/app/'}),
            script(src: 'http://test.server/app/./main.client.dart.js?v=1', async: true),
          ],
          body: p([]),
        ),
      );

      final response = await tester.request('/other/page');
      final scriptTag = response.document!.head!.querySelectorAll('script').single;
      expect(scriptTag.attributes['src'], 'http://test.server/app/./main.client.dart.js?v=1');
      expect(scriptTag.attributes.containsKey('async'), isTrue);
    });

    for (final attributes in [
      {'type': 'text/plain'},
      {'type': 'application/json'},
      {'type': 'importmap'},
      {'type': 'text/javascript; charset=utf-8'},
      {'noModule': ''},
      {'language': 'vbscript'},
    ]) {
      testServer('adds the entrypoint alongside an inert matching script with $attributes', (tester) async {
        tester.pumpComponent(
          Document(
            head: [
              script(src: '/main.client.dart.js', attributes: attributes),
            ],
            body: p([]),
          ),
        );

        final response = await tester.request('/');
        expect(_scriptSources(response, 'head script'), ['/main.client.dart.js', 'main.client.dart.js']);
      });
    }

    for (final attributes in [
      {'type': '  Application/JavaScript  '},
      {'type': 'Module', 'nomodule': ''},
      {'language': 'JavaScript'},
    ]) {
      testServer('keeps a matching script with $attributes', (tester) async {
        tester.pumpComponent(
          Document(
            head: [
              script(src: '/main.client.dart.js', attributes: attributes),
            ],
            body: p([]),
          ),
        );

        final response = await tester.request('/');
        expect(_scriptSources(response), ['/main.client.dart.js']);
      });
    }

    testServer('adds the entrypoint alongside scripts from a different directory or origin', (tester) async {
      tester.pumpComponent(
        Document(
          base: null,
          head: [
            script(src: 'main.client.dart.js'),
            script(src: '//cdn.example/main.client.dart.js'),
          ],
          body: p([]),
        ),
      );

      final response = await tester.request('/app/page', handlerPath: '/app');
      expect(_scriptSources(response), [
        'main.client.dart.js',
        '//cdn.example/main.client.dart.js',
        '/main.client.dart.js',
      ]);
    });

    testServer('adds an absolute entrypoint when no base sets a URL', (tester) async {
      tester.pumpComponent(
        Document(
          base: null,
          head: [
            .element(tag: 'base', attributes: {'target': '_blank'}),
          ],
          body: p([]),
        ),
      );

      final response = await tester.request('/blog/post');
      expect(_scriptSources(response), ['/main.client.dart.js']);
    });

    testServer('keeps an explicit client script added with Document.head', (tester) async {
      tester.pumpComponent(
        Document(
          body: .fragment([
            Document.head(children: [script(src: '/main.client.dart.js', defer: true)]),
            p([]),
          ]),
        ),
      );

      final response = await tester.request('/blog/post');
      expect(_scriptSources(response), ['/main.client.dart.js']);
    });

    testServer('keeps an explicit client script in the body', (tester) async {
      tester.pumpComponent(
        Document(
          body: div([
            p([]),
            script(src: '/main.client.dart.js', defer: true),
          ]),
        ),
      );

      final response = await tester.request('/blog/post');
      expect(_scriptSources(response), ['/main.client.dart.js']);
    });

    for (final tag in ['template', 'noscript']) {
      testServer('adds the entrypoint when its only script is in a $tag', (tester) async {
        tester.pumpComponent(
          Document(
            body: div([
              .element(
                tag: tag,
                children: [
                  div([script(src: '/main.client.dart.js', defer: true)]),
                ],
              ),
            ]),
          ),
        );

        // The browser never runs that script, so the client would not start.
        // The added script is relative to the base URL that the document sets by default.
        final response = await tester.request('/blog/post');
        expect(_scriptSources(response, 'head script'), ['main.client.dart.js']);
      });
    }

    testServer('keeps an explicit client script in a declarative shadow root', (tester) async {
      tester.pumpComponent(
        Document(
          body: div([
            .element(
              tag: 'template',
              attributes: {'shadowrootmode': 'open'},
              children: [script(src: '/main.client.dart.js', defer: true)],
            ),
          ]),
        ),
      );

      // The browser attaches the content of that template to the page, where its script runs.
      final response = await tester.request('/blog/post');
      expect(_scriptSources(response, 'head script'), isEmpty);
    });

    group('and a stylesheet', () {
      setUp(() {
        Jaspr.initializeApp(
          options: ServerOptions(clientId: 'main.client.dart.js', stylesId: 'styles.css'),
        );
      });

      String? stylesheetHref(DocumentResponse response) =>
          response.document!.querySelector('link[rel="stylesheet"]')!.attributes['href'];

      testServer('links both relative to the base URL', (tester) async {
        tester.pumpComponent(Document(base: '/app/', body: p([])));

        final response = await tester.request('/app/page');
        expect(_scriptSources(response), ['main.client.dart.js']);
        expect(stylesheetHref(response), 'styles.css');
      });

      testServer('links both from the root when no base sets a URL', (tester) async {
        tester.pumpComponent(
          Document(
            base: null,
            head: [
              .element(tag: 'base', attributes: {'target': '_blank'}),
            ],
            body: p([]),
          ),
        );

        final response = await tester.request('/blog/post');
        expect(_scriptSources(response), ['/main.client.dart.js']);
        expect(stylesheetHref(response), '/styles.css');
      });
    });
  });

  group('without a client entrypoint', () {
    setUp(() => Jaspr.initializeApp(options: ServerOptions()));

    testServer('adds no script', (tester) async {
      tester.pumpComponent(p([.text('No clients')]));

      final response = await tester.request('/');

      expect(_scriptSources(response), isEmpty);
    });
  });

  group('@client', () {
    setUpAll(() {
      Jaspr.initializeApp(
        options: ServerOptions(
          clientId: 'main.clients.dart.js',
          clients: {
            App1: ClientTarget<App1>('app1'),
            App2: ClientTarget<App2>('app2', params: (app) => {'count': app.count, 'label': app.label}),
            App3: ClientTarget<App3>('app3'),
            App4: ClientTarget<App4>('app4'),
            AppWithServerComponent: ClientTarget<AppWithServerComponent>(
              'app_with_server_component',
              params: (app) => {'child': app.child},
            ),
            AppWithApplyAndServerComponent: ClientTarget<AppWithApplyAndServerComponent>(
              'app_with_apply_and_server_component',
              params: (app) => {'child': app.child},
            ),
            AppWithMultipleServerComponents: ClientTarget<AppWithMultipleServerComponents>(
              'app_with_multiple_server_components',
              params: (app) => {'child1': app.child1, 'child2': app.child2},
            ),
            AppWithCustomModel: ClientTarget<AppWithCustomModel>(
              'app_with_custom_model',
              params: (app) => {'model': app.model.toRaw()},
            ),
          },
        ),
      );
    });

    test('omits the client script from a standalone fragment without client components', () async {
      final response = await renderComponent(div(id: 'fragment', []), standalone: true);

      expect(utf8.decode(response.body), '<div id="fragment"></div>\n');
    });

    test('includes the client script in a standalone fragment that renders a client component', () async {
      final response = await renderComponent(App1(), standalone: true);

      expect(
        utf8.decode(response.body),
        '<head><script src="/main.clients.dart.js" defer></script></head>\n'
        '<!--@app1-->\n'
        '<div data-app="1"></div>\n'
        '<!--/@app1-->\n',
      );
    });

    test('adds the client script inside the head of a template document', () async {
      const files = {
        'index.template.html':
            '<!DOCTYPE html><html><head><title>Template</title></head><body><div id="app"></div></body></html>',
      };
      final binding = ServerAppBinding(
        RequestLike(url: '/', basePath: '/', headers: const {}),
        loadFile: (name) async => files[name],
      );
      addTearDown(binding.detachRootComponent);
      binding.initializeOptions(Jaspr.options);
      binding.attachRootComponent(Document.template(attachTo: '#app', child: App1()));

      expect(
        utf8.decode(await binding.render()),
        '<!DOCTYPE html>\n'
        '<html>\n'
        '  <head><title>Template</title><script src="/main.clients.dart.js" defer></script></head>\n'
        '  <body><div id="app"><!--@app1--><div data-app="1"></div><!--/@app1--></div></body>\n'
        '</html>\n',
      );
    });

    testServer('adds component markers and script', (tester) async {
      tester.pumpComponent(App1());

      final response = await tester.request('/');

      expect(
        response.body,
        equals(
          '<!DOCTYPE html>\n'
          '<html>\n'
          '  <head><script src="/main.clients.dart.js" defer></script></head>\n'
          '  <body><!--@app1--><div data-app="1"></div><!--/@app1--></body>\n'
          '</html>\n'
          '',
        ),
      );
    });

    testServer('adds parameters as data', (tester) async {
      tester.pumpComponent(App2(count: 1, label: 'Test'));

      final response = await tester.request('/');

      expect(
        response.body,
        equals(
          '<!DOCTYPE html>\n'
          '<html>\n'
          '  <head><script src="/main.clients.dart.js" defer></script></head>\n'
          '  <body><!--@app2 data<{"count":1,"label":"Test"}>--><div data-app="2"></div><!--/@app2--></body>\n'
          '</html>\n'
          '',
        ),
      );
    });

    testServer('adds sync marker inside of component marker', (tester) async {
      tester.pumpComponent(App3());

      final response = await tester.request('/');

      expect(
        response.body,
        equals(
          '<!DOCTYPE html>\n'
          '<html>\n'
          '  <head><script src="/main.clients.dart.js" defer></script></head>\n'
          '  <body><!--@app3--><!--\${"count":3}--><div data-app="3"></div><!--/@app3--></body>\n'
          '</html>\n'
          '',
        ),
      );
    });

    testServer('adds sync marker inside of component marker with preload state', (tester) async {
      tester.pumpComponent(App4());

      final response = await tester.request('/');

      expect(
        response.body,
        equals(
          '<!DOCTYPE html>\n'
          '<html>\n'
          '  <head><script src="/main.clients.dart.js" defer></script></head>\n'
          '  <body><!--@app4--><!--\${"label":"world"}--><div data-app="4"></div><!--/@app4--></body>\n'
          '</html>\n'
          '',
        ),
      );
    });

    testServer('renders server components inside client components', (tester) async {
      tester.pumpComponent(AppWithServerComponent(child: span([text('Hello')])));

      final response = await tester.request('/');

      expect(
        response.body,
        equals(
          '<!DOCTYPE html>\n'
          '<html>\n'
          '  <head><script src="/main.clients.dart.js" defer></script></head>\n'
          '  <body>\n'
          '    <!--@app_with_server_component data<{"child":"s@1"}>-->\n'
          '    <div data-app="with-child"><!--s@1--><span>Hello</span><!--/s@1--></div>\n'
          '    <!--/@app_with_server_component-->\n'
          '  </body>\n'
          '</html>\n'
          '',
        ),
      );
    });

    testServer('renders multiple identical server components with shared IDs', (tester) async {
      final serverChild = span([text('Hello')]);
      tester.pumpComponent(AppWithMultipleServerComponents(child1: serverChild, child2: serverChild));

      final response = await tester.request('/');

      expect(
        response.body,
        equals(
          '<!DOCTYPE html>\n'
          '<html>\n'
          '  <head><script src="/main.clients.dart.js" defer></script></head>\n'
          '  <body>\n'
          '    <!--@app_with_multiple_server_components data<{"child1":"s@1","child2":"s@1"}>-->\n'
          '    <div data-app="with-multiple"><!--s@1--><span>Hello</span><!--/s@1--><!--s@1--><span>Hello</span><!--/s@1--></div>\n'
          '    <!--/@app_with_multiple_server_components-->\n'
          '  </body>\n'
          '</html>\n'
          '',
        ),
      );
    });

    testServer('renders client components nested inside server components nested inside client components', (
      tester,
    ) async {
      tester.pumpComponent(AppWithServerComponent(child: div([App1()])));

      final response = await tester.request('/');

      expect(
        response.body,
        equals(
          '<!DOCTYPE html>\n'
          '<html>\n'
          '  <head><script src="/main.clients.dart.js" defer></script></head>\n'
          '  <body>\n'
          '    <!--@app_with_server_component data<{"child":"s@1"}>-->\n'
          '    <div data-app="with-child"><!--s@1--><div><!--@app1--><div data-app="1"></div><!--/@app1--></div><!--/s@1--></div>\n'
          '    <!--/@app_with_server_component-->\n'
          '  </body>\n'
          '</html>\n'
          '',
        ),
      );
    });

    testServer('renders client components directly nested as server components inside client components', (
      tester,
    ) async {
      tester.pumpComponent(AppWithServerComponent(child: App1()));

      final response = await tester.request('/');

      expect(
        response.body,
        equals(
          '<!DOCTYPE html>\n'
          '<html>\n'
          '  <head><script src="/main.clients.dart.js" defer></script></head>\n'
          '  <body>\n'
          '    <!--@app_with_server_component data<{"child":"s@1"}>-->\n'
          '    <div data-app="with-child"><!--s@1--><!--@app1--><div data-app="1"></div><!--/@app1--><!--/s@1--></div>\n'
          '    <!--/@app_with_server_component-->\n'
          '  </body>\n'
          '</html>\n'
          '',
        ),
      );
    });

    testServer('does not serialize outer client applies onto client component directly nested as server component', (
      tester,
    ) async {
      tester.pumpComponent(
        Component.apply(
          classes: 'outer-apply',
          child: AppWithServerComponent(child: App1()),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        contains('<!--s@1--><!--@app1--><div data-app="1"></div><!--/@app1--><!--/s@1-->'),
      );
    });

    testServer(
      'serializes server-child root apply wrapper onto nested client component while excluding outer applies',
      (
        tester,
      ) async {
        tester.pumpComponent(
          Component.apply(
            classes: 'outer-apply',
            child: AppWithServerComponent(
              child: Component.apply(
                classes: 'server-only',
                child: App1(),
              ),
            ),
          ),
        );

        final response = await tester.request('/');

        expect(
          response.body,
          contains('<!--@app1 apply<[{"c":"server-only"}]>-->'),
        );
        expect(
          response.body,
          isNot(contains('<!--@app1 apply<[{"c":"server-only"},{"c":"outer-apply"}]>-->')),
        );
        expect(
          response.body,
          isNot(contains('<!--@app1 apply<[{"c":"outer-apply"}]>-->')),
        );
      },
    );

    testServer('renders server components inside custom model parameter', (tester) async {
      tester.pumpComponent(AppWithCustomModel(model: ModelWithComponent(span([text('Custom Model')]))));

      final response = await tester.request('/');

      expect(
        response.body,
        equals(
          '<!DOCTYPE html>\n'
          '<html>\n'
          '  <head><script src="/main.clients.dart.js" defer></script></head>\n'
          '  <body>\n'
          '    <!--@app_with_custom_model data<{"model":{"child":"s@1"}}>-->\n'
          '    <div data-app="with-model"><!--s@1--><span>Custom Model</span><!--/s@1--></div>\n'
          '    <!--/@app_with_custom_model-->\n'
          '  </body>\n'
          '</html>\n'
          '',
        ),
      );
    });

    testServer('encodes applied params above client component in marker', (tester) async {
      tester.pumpComponent(
        Component.apply(
          classes: 'outer-class',
          id: 'outer-id',
          child: App1(),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        equals(
          '<!DOCTYPE html>\n'
          '<html>\n'
          '  <head><script src="/main.clients.dart.js" defer></script></head>\n'
          '  <body>\n'
          '    <!--@app1 apply<[{"i":"outer-id","c":"outer-class"}]>-->\n'
          '    <div id="outer-id" class="outer-class" data-app="1"></div>\n'
          '    <!--/@app1-->\n'
          '  </body>\n'
          '</html>\n'
          '',
        ),
      );
    });

    testServer('encodes applied params above client component wrapping server component', (tester) async {
      tester.pumpComponent(
        Component.apply(
          target: const ApplyTarget.descendantWith(),
          classes: 'server-class',
          child: AppWithServerComponent(
            child: span(classes: 'child-class', [text('Hello')]),
          ),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        equals(
          '<!DOCTYPE html>\n'
          '<html>\n'
          '  <head><script src="/main.clients.dart.js" defer></script></head>\n'
          '  <body>\n'
          '    <!--@app_with_server_component data<{"child":"s@1"}> apply<[{"t":{"d":true},"c":"server-class"}]>-->\n'
          '    <div class="server-class" data-app="with-child">\n'
          '      <!--s@1-->\n'
          '      <span class="child-class server-class" data-j-apply="c:server-class">Hello</span>\n'
          '      <!--/s@1-->\n'
          '    </div>\n'
          '    <!--/@app_with_server_component-->\n'
          '  </body>\n'
          '</html>\n'
          '',
        ),
      );
    });
    testServer('does not encode direct child apply params when separated by a render element', (tester) async {
      tester.pumpComponent(
        Component.apply(
          target: ApplyTarget.anyChild,
          classes: 'parent-class',
          child: div([
            App1(),
          ]),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        equals(
          '<!DOCTYPE html>\n'
          '<html>\n'
          '  <head><script src="/main.clients.dart.js" defer></script></head>\n'
          '  <body><div class="parent-class"><!--@app1--><div data-app="1"></div><!--/@app1--></div></body>\n'
          '</html>\n'
          '',
        ),
      );
    });

    testServer('encodes descendant apply params even when separated by a render element', (tester) async {
      tester.pumpComponent(
        Component.apply(
          target: const ApplyTarget.descendantWith(),
          classes: 'descendant-class',
          child: div([
            App1(),
          ]),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        equals(
          '<!DOCTYPE html>\n'
          '<html>\n'
          '  <head><script src="/main.clients.dart.js" defer></script></head>\n'
          '  <body>\n'
          '    <div class="descendant-class">\n'
          '      <!--@app1 apply<[{"t":{"d":true},"c":"descendant-class"}]>-->\n'
          '      <div class="descendant-class" data-app="1"></div>\n'
          '      <!--/@app1-->\n'
          '    </div>\n'
          '  </body>\n'
          '</html>\n'
          '',
        ),
      );
    });

    testServer('does not add data-j-apply to server elements without client boundary above', (tester) async {
      tester.pumpComponent(
        div([
          Component.apply(
            classes: 'pure-server-applied',
            child: div([
              p([text('pure server')]),
            ]),
          ),
          App1(),
        ]),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        equals(
          '<!DOCTYPE html>\n'
          '<html>\n'
          '  <head><script src="/main.clients.dart.js" defer></script></head>\n'
          '  <body>\n'
          '    <div>\n'
          '      <div class="pure-server-applied"><p>pure server</p></div>\n'
          '      <!--@app1-->\n'
          '      <div data-app="1"></div>\n'
          '      <!--/@app1-->\n'
          '    </div>\n'
          '  </body>\n'
          '</html>\n'
          '',
        ),
      );
    });
    testServer('escapes special characters in data-j-apply on server components', (tester) async {
      tester.pumpComponent(
        Component.apply(
          target: const ApplyTarget.descendantWith(tag: 'span'),
          id: 'test;1,2%3',
          classes: 'c;1 c,2',
          child: AppWithServerComponent(
            child: span([text('Hello')]),
          ),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        contains('data-j-apply="i:test%3B1%2C2%253;c:c%3B1,c%2C2"'),
      );
    });
    testServer('encodes direct child apply params across fragments', (tester) async {
      tester.pumpComponent(
        Component.apply(
          classes: 'fragment-applied',
          child: Component.fragment([
            App1(),
          ]),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        contains('<!--@app1 apply<[{"c":"fragment-applied"}]>-->'),
      );
    });

    testServer('does not add data-j-apply for server-only apply inside server component', (tester) async {
      tester.pumpComponent(
        AppWithServerComponent(
          child: Component.apply(
            classes: 'server-only',
            child: span(classes: 'child-class', [text('Hello')]),
          ),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        contains('<span class="child-class server-only">Hello</span>'),
      );
      expect(
        response.body,
        isNot(contains('data-j-apply')),
      );
    });

    testServer('does not record applied id when child element owns an id in attributes map', (tester) async {
      tester.pumpComponent(
        Component.apply(
          target: const ApplyTarget.descendantWith(tag: 'span'),
          id: 'save',
          child: AppWithServerComponent(
            child: span(attributes: {'id': 'save'}, [text('Hello')]),
          ),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        contains('<span id="save">Hello</span>'),
      );
      expect(
        response.body,
        isNot(contains('data-j-apply')),
      );
    });

    testServer('does not record applied class attribute when child element has dedicated classes', (tester) async {
      tester.pumpComponent(
        Component.apply(
          target: const ApplyTarget.descendantWith(tag: 'span'),
          attributes: const {'class': 'highlight'},
          child: AppWithServerComponent(
            child: span(classes: 'label', [text('Hello')]),
          ),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        contains('<span class="label">Hello</span>'),
      );
      expect(
        response.body,
        isNot(contains('data-j-apply')),
      );
    });

    testServer('does not record applied style property when child element owns style in attributes map', (
      tester,
    ) async {
      tester.pumpComponent(
        Component.apply(
          target: const ApplyTarget.descendantWith(tag: 'span'),
          styles: Styles(color: Colors.red),
          child: AppWithServerComponent(
            child: span(attributes: {'style': 'color: red'}, [text('Hello')]),
          ),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        contains('<span style="color: red">Hello</span>'),
      );
      expect(
        response.body,
        isNot(contains('data-j-apply')),
      );
    });

    testServer('does not apply wrapper styles when child element owns inline styles in attributes map', (
      tester,
    ) async {
      tester.pumpComponent(
        Component.apply(
          target: const ApplyTarget.descendantWith(tag: 'span'),
          styles: Styles(color: Colors.red, margin: Margin.all(8.px)),
          child: AppWithServerComponent(
            child: span(attributes: {'style': 'color: red'}, [text('Hello')]),
          ),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        isNot(contains('data-j-apply')),
      );
      expect(
        response.body,
        contains('style="color: red"'),
      );
    });

    testServer('does not emit duplicate class attributes when child has class in attributes map', (tester) async {
      tester.pumpComponent(
        Component.apply(
          target: const ApplyTarget.descendantWith(tag: 'span'),
          classes: 'highlight',
          child: AppWithServerComponent(
            child: span(attributes: {'class': 'label'}, [text('Hello')]),
          ),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        contains('<span class="label">Hello</span>'),
      );
      expect(
        response.body,
        isNot(contains('data-j-apply')),
      );
      final spanMatch = RegExp(r'<span[^>]*>').firstMatch(response.body)!.group(0)!;
      expect('class='.allMatches(spanMatch).length, equals(1));
    });

    // To be revisited: CSS shorthand and longhand property overlap.
    testServer(
      'does not apply wrapper longhand style when child defines shorthand style',
      (tester) async {
        tester.pumpComponent(
          Component.apply(
            target: const ApplyTarget.descendantWith(tag: 'span'),
            styles: Styles(margin: Margin.only(left: 8.px)),
            child: AppWithServerComponent(
              child: span(styles: Styles(margin: Margin.all(4.px)), [text('Hello')]),
            ),
          ),
        );

        final response = await tester.request('/');

        expect(
          response.body,
          contains('<span style="margin: 4px">Hello</span>'),
        );
        expect(
          response.body,
          isNot(contains('data-j-apply')),
        );
      },
      skip: true,
    );

    // To be revisited: CSS shorthand and longhand property overlap.
    testServer(
      'does not apply wrapper shorthand style when child defines longhand style',
      (tester) async {
        tester.pumpComponent(
          Component.apply(
            target: const ApplyTarget.descendantWith(tag: 'span'),
            styles: Styles(margin: Margin.all(8.px)),
            child: AppWithServerComponent(
              child: span(styles: Styles(margin: Margin.only(left: 4.px)), [text('Hello')]),
            ),
          ),
        );

        final response = await tester.request('/');

        expect(
          response.body,
          contains('<span style="margin-left: 4px">Hello</span>'),
        );
        expect(
          response.body,
          isNot(contains('data-j-apply')),
        );
      },
      skip: true,
    );

    testServer('preserves child inline styles with semicolons inside quotes and data URLs when applying classes', (
      tester,
    ) async {
      tester.pumpComponent(
        Component.apply(
          target: const ApplyTarget.descendantWith(tag: 'span'),
          classes: 'applied-class',
          child: AppWithServerComponent(
            child: span(
              attributes: {
                'style':
                    'font-family: "A;B"; background-image: url("data:image/svg+xml;utf8,<svg>;<circle/>"); color: red',
              },
              [text('Hello')],
            ),
          ),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        contains('class="applied-class"'),
      );
      expect(
        response.body,
        contains('data-j-apply="c:applied-class"'),
      );
      expect(
        response.body,
        contains('font-family: &quot;A;B&quot;'),
      );
      expect(
        response.body,
        contains('background-image: url(&quot;data:image/svg+xml;utf8,&lt;svg&gt;;&lt;circle/&gt;&quot;)'),
      );
      expect(
        response.body,
        contains('color: red'),
      );
    });

    testServer('preserves casing of CSS custom properties in child inline styles and ignores wrapper styles', (
      tester,
    ) async {
      tester.pumpComponent(
        Component.apply(
          target: const ApplyTarget.descendantWith(tag: 'span'),
          styles: Styles(raw: {'--brandColor': 'blue', '--otherColor': 'green'}),
          child: AppWithServerComponent(
            child: span(
              attributes: {
                'style': '--brandColor: red; color: var(--brandColor)',
              },
              [text('Hello')],
            ),
          ),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        contains('<span style="--brandColor: red; color: var(--brandColor)">Hello</span>'),
      );
      expect(
        response.body,
        isNot(contains('data-j-apply')),
      );
    });

    testServer('only includes client-managed params in data-j-apply when server component has its own apply', (
      tester,
    ) async {
      tester.pumpComponent(
        Component.apply(
          target: const ApplyTarget.descendantWith(tag: 'span'),
          classes: 'client-managed',
          child: AppWithServerComponent(
            child: Component.apply(
              classes: 'server-only',
              child: span(classes: 'child-class', [text('Hello')]),
            ),
          ),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        contains('<span class="child-class server-only client-managed" data-j-apply="c:client-managed">Hello</span>'),
      );
    });

    testServer('emits data-j-apply for apply inside a client component nested in a server component', (tester) async {
      tester.pumpComponent(
        AppWithServerComponent(
          child: div([
            Component.apply(
              target: const ApplyTarget.descendantWith(tag: 'span'),
              classes: 'inner-client-applied',
              child: AppWithServerComponent(
                child: span(classes: 'child-class', [text('Hello')]),
              ),
            ),
          ]),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        contains('<span class="child-class inner-client-applied" data-j-apply="c:inner-client-applied">Hello</span>'),
      );
    });

    testServer(
      'handles nested alternating server-client boundaries by isolating outer applies from inner server components',
      (tester) async {
        tester.pumpComponent(
          Component.apply(
            target: const ApplyTarget.descendantWith(tag: 'span'),
            classes: 'outer-applied',
            child: AppWithServerComponent(
              child: div([
                Component.apply(
                  target: const ApplyTarget.descendantWith(tag: 'span'),
                  classes: 'inner-client-applied',
                  child: AppWithServerComponent(
                    child: span(classes: 'child-class', [text('Hello')]),
                  ),
                ),
              ]),
            ),
          ),
        );

        final response = await tester.request('/');

        expect(
          response.body,
          contains(
            '<span class="child-class inner-client-applied outer-applied" data-j-apply="c:inner-client-applied,outer-applied">Hello</span>',
          ),
        );
      },
    );

    testServer('includes both outer and client-defined applies in data-j-apply while excluding server-only applies', (
      tester,
    ) async {
      tester.pumpComponent(
        Component.apply(
          target: const ApplyTarget.descendantWith(tag: 'span'),
          classes: 'outer-applied',
          child: AppWithApplyAndServerComponent(
            child: Component.apply(
              target: const ApplyTarget.descendantWith(tag: 'span'),
              classes: 'server-only',
              child: span(classes: 'child-class', [text('Hello')]),
            ),
          ),
        ),
      );

      final response = await tester.request('/');

      expect(
        response.body,
        contains(
          '<span class="child-class server-only client-applied outer-applied" data-j-apply="c:client-applied,outer-applied">Hello</span>',
        ),
      );
    });
  });
}
