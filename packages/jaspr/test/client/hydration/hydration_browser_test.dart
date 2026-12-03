@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:jaspr/client.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/src/client/dom_render_object.dart' show RootDomRenderObject;
import 'package:jaspr/src/dom/validator.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:universal_web/web.dart';

void main() {
  group('hydration browser test', () {
    testClient('should hydrate elements', (tester) async {
      window.document.body!.innerHTML = '<div><p>Hello <b>World</b>!</p></div>'.toJS;

      final divElement = window.document.querySelector('body div')!;
      final pElement = window.document.querySelector('body p')!;
      final bElement = window.document.querySelector('body b')!;

      expect(divElement.parentNode, equals(window.document.body));
      expect(pElement.parentNode, equals(divElement));
      expect(bElement.parentNode, equals(pElement));

      final pKey = GlobalNodeKey();
      final bKey = GlobalNodeKey();

      tester.pumpComponent(
        div([
          p(key: pKey, [
            Component.text('Hello '),
            b(key: bKey, [Component.text('World2')]),
            Component.text('!'),
          ]),
        ]),
      );

      expect(divElement.parentNode, equals(window.document.body));
      expect(pElement.parentNode, equals(divElement));
      expect(bElement.parentNode, equals(pElement));

      expect(pKey.currentNode, equals(pElement));
      expect(bKey.currentNode, equals(bElement));

      expect(bElement.textContent, equals('World2'));
    });

    testClient('should find and hydrate marker', (tester) async {
      final marker = DomValidator.clientMarkerPrefix;
      window.document.body!.innerHTML =
          '<div>'
                  '  <p>A</p>'
                  '  <!--${marker}app-->'
                  '  <p>B</p>'
                  '  <!--/${marker}app-->'
                  '</div>'
              .toJS;

      final divElement = window.document.querySelector('body div')!;
      final p1Element = window.document.querySelector('body p:first-child')!;
      final p2Element = window.document.querySelector('body p:last-child')!;

      expect(divElement.parentNode, equals(window.document.body));
      expect(p1Element.parentNode, equals(divElement));
      expect(p1Element.textContent, equals('A'));
      expect(p2Element.parentNode, equals(divElement));
      expect(p2Element.textContent, equals('B'));

      Jaspr.initializeApp(
        options: ClientOptions(
          clients: {
            'app': ClientLoader((_) => p([Component.text('C')])),
          },
        ),
      );

      runApp(const ClientApp());
      await pumpEventQueue();

      expect(divElement.parentNode, equals(window.document.body));
      expect(p1Element.parentNode, equals(divElement));
      expect(p1Element.textContent, equals('A'));
      expect(p2Element.parentNode, equals(divElement));
      expect(p2Element.textContent, equals('C'));
    });

    testClient('should mount Component.apply from marker during hydration', (tester) async {
      final marker = DomValidator.clientMarkerPrefix;
      window.document.body!.innerHTML =
          '<div>'
                  '  <!--${marker}app_apply apply<[{"c":"applied-from-marker","i":"applied-id"}]>-->'
                  '  <p>Content</p>'
                  '  <!--/${marker}app_apply-->'
                  '</div>'
              .toJS;

      final pElement = window.document.querySelector('body p')!;
      expect(pElement.textContent, equals('Content'));

      Jaspr.initializeApp(
        options: ClientOptions(
          clients: {
            'app_apply': ClientLoader((_) => p([Component.text('Hydrated')])),
          },
        ),
      );

      runApp(const ClientApp());
      await pumpEventQueue();

      expect(pElement.textContent, equals('Hydrated'));
      expect(pElement.id, equals('applied-id'));
      expect(pElement.className, equals('applied-from-marker'));
    });

    testClient('should find and hydrate multiple markers with params', (tester) async {
      final marker = DomValidator.clientMarkerPrefix;
      window.document.body!.innerHTML =
          '<div>'
                  '  <!--${marker}app data<{"name": "A"}>-->'
                  '  <p>Hello</p>'
                  '  <!--/${marker}app-->'
                  '  <!--${marker}app data<{"name": "B"}>-->'
                  '  <p>Hello</p>'
                  '  <!--/${marker}app-->'
                  '</div>'
              .toJS;

      final divElement = window.document.querySelector('body div')!;
      final p1Element = window.document.querySelector('body p:first-child')!;
      final p2Element = window.document.querySelector('body p:last-child')!;

      expect(divElement.parentNode, equals(window.document.body));
      expect(p1Element.parentNode, equals(divElement));
      expect(p1Element.textContent, equals('Hello'));
      expect(p2Element.parentNode, equals(divElement));
      expect(p2Element.textContent, equals('Hello'));

      Jaspr.initializeApp(
        options: ClientOptions(
          clients: {
            'app': ClientLoader((params) => p([Component.text('Hello ${params.get<String>('name')}')])),
          },
        ),
      );

      runApp(const ClientApp());
      await pumpEventQueue();

      expect(divElement.parentNode, equals(window.document.body));
      expect(p1Element.parentNode, equals(divElement));
      expect(p1Element.textContent, equals('Hello A'));
      expect(p2Element.parentNode, equals(divElement));
      expect(p2Element.textContent, equals('Hello B'));
    });

    testClient('should find and hydrate client component with nested server component', (tester) async {
      final marker = DomValidator.clientMarkerPrefix;
      window.document.body!.innerHTML =
          '<div>'
                  '  <!--${marker}app data<{"child":"s${marker}1"}>-->'
                  '  <p>'
                  '    <!--s${marker}1-->'
                  '    <span>Server Element</span>'
                  '    <!--/s${marker}1-->'
                  '  </p>'
                  '  <!--/${marker}app-->'
                  '</div>'
              .toJS;

      final divElement = window.document.querySelector('body div')!;
      final pElement = window.document.querySelector('body p')!;
      final spanElement = window.document.querySelector('body span')!;

      expect(divElement.parentNode, equals(window.document.body));
      expect(pElement.parentNode, equals(divElement));
      expect(spanElement.parentNode, equals(pElement));
      expect(spanElement.textContent, equals('Server Element'));

      Jaspr.initializeApp(
        options: ClientOptions(
          clients: {
            'app': ClientLoader((params) {
              return p(classes: 'hydrated', [
                params.mount(params.get<String>('child')),
              ]);
            }),
          },
        ),
      );

      tester.pumpComponent(const ClientApp());
      await pumpEventQueue();

      expect(divElement.parentNode, equals(window.document.body));
      expect(pElement.parentNode, equals(divElement));
      expect(pElement.className, 'hydrated');
      expect(spanElement.parentNode, equals(pElement));
      expect(spanElement.textContent, equals('Server Element'));
    });

    testClient('should find and hydrate client component with custom model using mount callback', (tester) async {
      final marker = DomValidator.clientMarkerPrefix;
      window.document.body!.innerHTML =
          '<div>'
                  '  <!--${marker}app data<{"model":{"title":"Custom Card","child":"s${marker}1"}}>-->'
                  '  <div class="card">'
                  '    <h1>Custom Card</h1>'
                  '    <button>Count: 0</button>'
                  '    <!--s${marker}1-->'
                  '    <span>Server Element</span>'
                  '    <!--/s${marker}1-->'
                  '  </div>'
                  '  <!--/${marker}app-->'
                  '</div>'
              .toJS;

      final divElement = window.document.querySelector('body div')!;
      final cardElement = window.document.querySelector('body .card')!;
      final h1Element = window.document.querySelector('body h1')!;
      final buttonElement = window.document.querySelector('body button')! as HTMLElement;
      final spanElement = window.document.querySelector('body span')!;

      expect(divElement.parentNode, equals(window.document.body));
      expect(cardElement.parentNode, equals(divElement));
      expect(h1Element.parentNode, equals(cardElement));
      expect(h1Element.textContent, equals('Custom Card'));
      expect(buttonElement.parentNode, equals(cardElement));
      expect(buttonElement.textContent, equals('Count: 0'));
      expect(spanElement.parentNode, equals(cardElement));
      expect(spanElement.textContent, equals('Server Element'));

      Jaspr.initializeApp(
        options: ClientOptions(
          clients: {
            'app': ClientLoader((params) {
              final model = ModelWithComponentMount.fromRaw(
                params.get<Map<String, dynamic>>('model'),
                params.mount,
              );
              return CustomModelCardComponent(model: model);
            }),
          },
        ),
      );

      tester.pumpComponent(const ClientApp());
      await pumpEventQueue();

      expect(divElement.parentNode, equals(window.document.body));
      expect(cardElement.parentNode, equals(divElement));
      expect(cardElement.className, 'card hydrated');
      expect(h1Element.parentNode, equals(cardElement));
      expect(h1Element.textContent, equals('Custom Card'));
      expect(spanElement.parentNode, equals(cardElement));
      expect(spanElement.textContent, equals('Server Element'));

      buttonElement.click();
      await pumpEventQueue();

      expect(buttonElement.textContent, equals('Count: 1'));
      expect(spanElement.parentNode, equals(cardElement));
      expect(spanElement.textContent, equals('Server Element'));
    });

    testClient('should find and hydrate client component with custom model using named mount callback', (tester) async {
      final marker = DomValidator.clientMarkerPrefix;
      window.document.body!.innerHTML =
          '<div>'
                  '  <!--${marker}app data<{"model":{"child":"s${marker}1"}}>-->'
                  '  <p>'
                  '    <!--s${marker}1-->'
                  '    <span>Server Element</span>'
                  '    <!--/s${marker}1-->'
                  '  </p>'
                  '  <!--/${marker}app-->'
                  '</div>'
              .toJS;

      final divElement = window.document.querySelector('body div')!;
      final pElement = window.document.querySelector('body p')!;
      final spanElement = window.document.querySelector('body span')!;

      expect(divElement.parentNode, equals(window.document.body));
      expect(pElement.parentNode, equals(divElement));
      expect(spanElement.parentNode, equals(pElement));
      expect(spanElement.textContent, equals('Server Element'));

      Jaspr.initializeApp(
        options: ClientOptions(
          clients: {
            'app': ClientLoader((params) {
              final model = ModelWithNamedMount.fromRaw(
                params.get<Map<String, dynamic>>('model'),
                mount: params.mount,
              );
              return p(classes: 'hydrated', [model.child]);
            }),
          },
        ),
      );

      tester.pumpComponent(const ClientApp());
      await pumpEventQueue();

      expect(divElement.parentNode, equals(window.document.body));
      expect(pElement.parentNode, equals(divElement));
      expect(pElement.className, 'hydrated');
      expect(spanElement.parentNode, equals(pElement));
      expect(spanElement.textContent, equals('Server Element'));
    });

    testClient('should find and hydrate nested client component inside server component', (tester) async {
      final marker = DomValidator.clientMarkerPrefix;
      window.document.body!.innerHTML =
          '<div>'
                  '  <!--${marker}app data<{"child":"s${marker}1"}>-->'
                  '  <div>'
                  '    <!--s${marker}1-->'
                  '    <p>'
                  '      <span>Server Element</span>'
                  '      <!--${marker}subapp data<{"name":"Nested Client"}>-->'
                  '      <strong>Fallback</strong>'
                  '      <!--/${marker}subapp-->'
                  '    </p>'
                  '    <!--/s${marker}1-->'
                  '  </div>'
                  '  <!--/${marker}app-->'
                  '</div>'
              .toJS;

      final divElement = window.document.querySelector('body div')!;
      final outerDivElement = window.document.querySelector('body div > div')!;
      final pElement = window.document.querySelector('body p')!;
      final spanElement = window.document.querySelector('body span')!;
      final strongElement = window.document.querySelector('body strong')!;

      expect(divElement.parentNode, equals(window.document.body));
      expect(outerDivElement.parentNode, equals(divElement));
      expect(pElement.parentNode, equals(outerDivElement));
      expect(spanElement.parentNode, equals(pElement));
      expect(strongElement.parentNode, equals(pElement));
      expect(strongElement.textContent, equals('Fallback'));

      Jaspr.initializeApp(
        options: ClientOptions(
          clients: {
            'app': ClientLoader((params) {
              return div(classes: 'hydrated', [params.mount(params.get<String>('child'))]);
            }),
            'subapp': ClientLoader((params) {
              return strong(classes: 'hydrated', [Component.text('Hello ${params.get<String>('name')}')]);
            }),
          },
        ),
      );

      runApp(const ClientApp());
      await pumpEventQueue();

      expect(divElement.parentNode, equals(window.document.body));
      expect(outerDivElement.parentNode, equals(divElement));
      expect(outerDivElement.className, 'hydrated');
      expect(pElement.parentNode, equals(outerDivElement));
      expect(spanElement.parentNode, equals(pElement));
      expect(strongElement.parentNode, equals(pElement));
      expect(strongElement.className, 'hydrated');
      expect(strongElement.textContent, equals('Hello Nested Client'));
    });

    testClient('should find and hydrate client component with nested client component as parameter', (tester) async {
      final marker = DomValidator.clientMarkerPrefix;
      window.document.body!.innerHTML =
          '<div>'
                  '  <!--${marker}app data<{"child":"s${marker}1"}>-->'
                  '  <div>'
                  '    <!--s${marker}1-->'
                  '    <!--${marker}subapp data<{"name":"Nested Client"}>-->'
                  '    <strong>Fallback</strong>'
                  '    <!--/${marker}subapp-->'
                  '    <!--/s${marker}1-->'
                  '  </div>'
                  '  <!--/${marker}app-->'
                  '</div>'
              .toJS;

      final divElement = window.document.querySelector('body div')!;
      final outerDivElement = window.document.querySelector('body div > div')!;
      final strongElement = window.document.querySelector('body strong')!;

      expect(divElement.parentNode, equals(window.document.body));
      expect(outerDivElement.parentNode, equals(divElement));
      expect(strongElement.parentNode, equals(outerDivElement));
      expect(strongElement.textContent, equals('Fallback'));

      Jaspr.initializeApp(
        options: ClientOptions(
          clients: {
            'app': ClientLoader((params) {
              return div(classes: 'hydrated', [params.mount(params.get<String>('child'))]);
            }),
            'subapp': ClientLoader((params) {
              return strong(classes: 'hydrated', [Component.text('Hello ${params.get<String>('name')}')]);
            }),
          },
        ),
      );

      tester.pumpComponent(const ClientApp());
      await pumpEventQueue();

      expect(divElement.parentNode, equals(window.document.body));
      expect(outerDivElement.parentNode, equals(divElement));
      expect(outerDivElement.className, 'hydrated');
      expect(strongElement.parentNode, equals(outerDivElement));
      expect(strongElement.className, 'hydrated');
      expect(strongElement.textContent, equals('Hello Nested Client'));
    });

    testClient('hydrates a nested client in a new parent and inserts a sibling after attachment', (tester) async {
      final marker = DomValidator.clientMarkerPrefix;
      window.document.body!.innerHTML =
          '<!--${marker}outer data<{"child":"s${marker}1"}>-->'
                  '<div><!--s${marker}1-->'
                  '<!--${marker}inner--><button>Add</button><!--/${marker}inner-->'
                  '<!--/s${marker}1--></div>'
                  '<!--/${marker}outer-->'
              .toJS;
      final addButton = window.document.querySelector('button')! as HTMLButtonElement;
      final start = addButton.previousSibling!;
      final end = addButton.nextSibling!;
      var showSibling = false;

      Jaspr.initializeApp(
        options: ClientOptions(
          clients: {
            'outer': ClientLoader((params) => section([params.mount(params.get<String>('child'))])),
            'inner': ClientLoader(
              (_) => StatefulBuilder(
                builder: (context, setState) => .fragment([
                  button(onClick: () => setState(() => showSibling = true), [.text('Add')]),
                  if (showSibling) span([.text('Added')]),
                ]),
              ),
            ),
          },
        ),
      );

      tester.pumpComponent(const ClientApp());
      await pumpEventQueue();

      final newParent = window.document.querySelector('section')!;
      expect(addButton.parentNode, newParent);
      expect(start.nextSibling, addButton);
      expect(addButton.nextSibling, end);

      addButton.click();
      await pumpEventQueue();

      final added = newParent.querySelector('span')!;
      expect(addButton.nextSibling, added);
      expect(added.nextSibling, end);
    });

    testClient('creates a nested client\'s elements in the namespace of its new parent', (tester) async {
      final marker = DomValidator.clientMarkerPrefix;
      window.document.body!.innerHTML =
          '<!--${marker}outer data<{"child":"s${marker}1"}>-->'
                  '<div><!--s${marker}1-->'
                  '<!--${marker}inner--><!--/${marker}inner-->'
                  '<!--/s${marker}1--></div>'
                  '<!--/${marker}outer-->'
              .toJS;

      Jaspr.initializeApp(
        options: ClientOptions(
          clients: {
            'outer': ClientLoader((params) => svg([params.mount(params.get<String>('child'))])),
            'inner': ClientLoader((_) => const circle([])),
          },
        ),
      );

      tester.pumpComponent(const ClientApp());
      await pumpEventQueue();

      final circleElement = window.document.querySelector('circle')!;
      expect(circleElement.parentNode, window.document.querySelector('svg'));
      expect(circleElement.namespaceURI, 'http://www.w3.org/2000/svg');
    });

    testClient(
      'should apply inherited dom params from outer client component to inner client component via server slot',
      (tester) async {
        final marker = DomValidator.clientMarkerPrefix;
        window.document.body!.innerHTML =
            '<div>'
                    '  <!--${marker}outer data<{"child":"s${marker}1"}>-->'
                    '  <!--s${marker}1-->'
                    '  <!--${marker}inner-->'
                    '  <button class="highlighted" data-outer="true">Click me</button>'
                    '  <!--/${marker}inner-->'
                    '  <!--/s${marker}1-->'
                    '  <!--/${marker}outer-->'
                    '</div>'
                .toJS;

        final buttonElement = window.document.querySelector('button')!;
        expect(buttonElement.classList.contains('highlighted'), isTrue);
        expect(buttonElement.getAttribute('data-outer'), equals('true'));

        Jaspr.initializeApp(
          options: ClientOptions(
            clients: {
              'outer': ClientLoader((params) {
                return Component.apply(
                  classes: 'highlighted',
                  attributes: const {'data-outer': 'true'},
                  child: params.mount(params.get<String>('child')),
                );
              }),
              'inner': ClientLoader((_) {
                return button([Component.text('Click me')]);
              }),
            },
          ),
        );

        tester.pumpComponent(const ClientApp());
        await pumpEventQueue();

        final buttonHydrated = window.document.querySelector('button')!;
        expect(buttonHydrated.classList.contains('highlighted'), isTrue);
        expect(buttonHydrated.getAttribute('data-outer'), equals('true'));
      },
    );

    testClient('should reload client components and update parameters/sync state on performReload', (tester) async {
      final marker = DomValidator.clientMarkerPrefix;
      window.document.body!.innerHTML =
          '<div>'
                  '  <!--${marker}app data<{"name": "A"}>-->'
                  '  <!--\${"count": 1}-->'
                  '  <p>Fallback</p>'
                  '  <!--/${marker}app-->'
                  '</div>'
              .toJS;

      final divElement = window.document.querySelector('body div')!;
      final pElement = window.document.querySelector('body p')!;

      expect(divElement.parentNode, equals(window.document.body));
      expect(pElement.parentNode, equals(divElement));
      expect(pElement.textContent, equals('Fallback'));

      Jaspr.initializeApp(
        options: ClientOptions(
          clients: {
            'app': ClientLoader((params) {
              return ReloadTestComponent(name: params.get<String>('name'));
            }),
          },
        ),
      );

      tester.pumpComponent(const ClientApp());
      await pumpEventQueue();

      final pElementHydrated = window.document.querySelector('body p')!;
      expect(pElementHydrated.textContent, equals('Hello A, Count: 1'));

      // Perform reload with updated options/sync state
      final newBody = window.document.createElement('body') as HTMLBodyElement;
      newBody.innerHTML =
          '<div>'
                  '  <!--${marker}app data<{"name": "B"}>-->'
                  '  <!--\${"count": 2}-->'
                  '  <p>Fallback</p>'
                  '  <!--/${marker}app-->'
                  '</div>'
              .toJS;

      final rootElement = tester.binding.rootElement!;
      final rootRenderObject = rootElement.renderObject as RootDomRenderObject;
      rootRenderObject.setRootNode(newBody);
      rootElement.owner.performReload(rootElement);

      window.document.body!.replaceWith(newBody);
      await pumpEventQueue();

      final pElementReloaded = window.document.querySelector('body p')!;
      expect(pElementReloaded.textContent, equals('Hello B, Count: 2'));
    });

    testClient(
      'should mount server component multiple times up to rendered count and return empty for additional mounts',
      (tester) async {
        final marker = DomValidator.clientMarkerPrefix;
        window.document.body!.innerHTML =
            '<div>'
                    '  <!--${marker}app data<{"child":"s${marker}1"}>-->'
                    '  <div>'
                    '    <!--s${marker}1-->'
                    '    <span>Server Element</span>'
                    '    <!--/s${marker}1-->'
                    '  </div>'
                    '  <!--/${marker}app-->'
                    '</div>'
                .toJS;

        Jaspr.initializeApp(
          options: ClientOptions(
            clients: {
              'app': ClientLoader((params) {
                final child = params.get<String>('child');
                return div([
                  params.mount(child), // 1st mount -> mounts s1
                  params.mount(child), // 2nd mount -> empty component
                ]);
              }),
            },
          ),
        );

        tester.pumpComponent(const ClientApp());
        await pumpEventQueue();

        final divElement = window.document.querySelector('body div')!;
        // Inner HTML should only contain one span (from the first mount) and the empty text node from the second mount
        expect(
          (divElement.innerHTML as JSString).toDart.replaceAll(RegExp(r'\s+'), ''),
          contains('<span>ServerElement</span>'),
        );
      },
    );

    testClient('should mount multiple identical server components sequentially using name matching', (tester) async {
      final marker = DomValidator.clientMarkerPrefix;
      window.document.body!.innerHTML =
          '<div>'
                  '  <!--${marker}app data<{"child":"s${marker}1"}>-->'
                  '  <div>'
                  '    <!--s${marker}1-->'
                  '    <span>First Element</span>'
                  '    <!--/s${marker}1-->'
                  '    <!--s${marker}1-->'
                  '    <span>Second Element</span>'
                  '    <!--/s${marker}1-->'
                  '  </div>'
                  '  <!--/${marker}app-->'
                  '</div>'
              .toJS;

      Jaspr.initializeApp(
        options: ClientOptions(
          clients: {
            'app': ClientLoader((params) {
              final child = params.get<String>('child');
              return div([
                params.mount(child), // 1st mount -> mounts the first s1
                params.mount(child), // 2nd mount -> mounts the second s1
              ]);
            }),
          },
        ),
      );

      tester.pumpComponent(const ClientApp());
      await pumpEventQueue();

      final divElement = window.document.querySelector('body div div')!;
      expect(
        (divElement.innerHTML as JSString).toDart.replaceAll(RegExp(r'\s+'), ''),
        contains('<span>FirstElement</span>'),
      );
      expect(
        (divElement.innerHTML as JSString).toDart.replaceAll(RegExp(r'\s+'), ''),
        contains('<span>SecondElement</span>'),
      );
    });
  });
}

class ReloadTestComponent extends StatefulComponent {
  const ReloadTestComponent({required this.name, super.key});
  final String name;
  @override
  State<ReloadTestComponent> createState() => ReloadTestComponentState();
}

class ReloadTestComponentState extends State<ReloadTestComponent>
    with SyncStateMixin<ReloadTestComponent, Map<String, dynamic>> {
  int count = 0;

  @override
  void updateState(Map<String, dynamic> value) {
    count = value['count'] as int;
  }

  @override
  Map<String, dynamic> getState() => {'count': count};

  @override
  Component build(BuildContext context) {
    return p([Component.text('Hello ${component.name}, Count: $count')]);
  }
}

class ModelWithComponentMount {
  const ModelWithComponentMount({required this.title, required this.child});

  final String title;
  final Component child;

  factory ModelWithComponentMount.fromRaw(
    Map<String, dynamic> raw,
    ComponentMount mount,
  ) {
    return ModelWithComponentMount(
      title: raw['title'] as String,
      child: mount(raw['child'] as String),
    );
  }
}

class ModelWithNamedMount {
  const ModelWithNamedMount({required this.child});

  final Component child;

  factory ModelWithNamedMount.fromRaw(
    Map<String, dynamic> raw, {
    required ComponentMount mount,
  }) {
    return ModelWithNamedMount(
      child: mount(raw['child'] as String),
    );
  }
}

class CustomModelCardComponent extends StatefulComponent {
  const CustomModelCardComponent({required this.model, super.key});

  final ModelWithComponentMount model;

  @override
  State<CustomModelCardComponent> createState() => _CustomModelCardComponentState();
}

class _CustomModelCardComponentState extends State<CustomModelCardComponent> {
  int count = 0;

  @override
  Component build(BuildContext context) {
    return div(classes: 'card hydrated', [
      h1([Component.text(component.model.title)]),
      button(
        onClick: () {
          setState(() {
            count++;
          });
        },
        [Component.text('Count: $count')],
      ),
      component.model.child,
    ]);
  }
}
