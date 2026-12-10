@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:jaspr/client.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/src/dom/validator.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:universal_web/web.dart' as web;

void main() {
  test('supports options without client registrations', () {
    final options = ClientOptions();
    Jaspr.initializeApp(options: options);

    expect(Jaspr.options, same(options));
    expect(Jaspr.clients, isEmpty);
  });

  test('clears cached registrations when initialized again', () {
    Jaspr.initializeApp(
      options: ClientOptions(clients: () => {'counter': ClientLoader((_) => const _Counter('counter', 'Initial'))}),
    );
    expect(Jaspr.clients, contains('counter'));

    Jaspr.initializeApp();

    expect(Jaspr.clients, isEmpty);
  });

  test('keeps loaded state across invalidation only for the same loader', () async {
    Future<void> loadFirst() async {}
    Future<void> loadSecond() async {}
    var loader = loadFirst;
    Jaspr.initializeApp(
      options: ClientOptions(
        clients: () => {'counter': ClientLoader((_) => const _Counter('counter', 'Initial'), loader: loader)},
      ),
    );

    expect(Jaspr.clients['counter']!.loadedBuilder, isA<Future<Object?>>());
    await Jaspr.clients['counter']!.loadedBuilder;

    Jaspr.invalidateClients();
    expect(Jaspr.clients['counter']!.loadedBuilder, isNot(isA<Future<Object?>>()));

    // Names can move to another library, which then still needs to load.
    loader = loadSecond;
    Jaspr.invalidateClients();
    expect(Jaspr.clients['counter']!.loadedBuilder, isA<Future<Object?>>());
  });

  testClient('keeps counter state when a new library takes its short marker name', (tester) async {
    var added = false;
    final loads = <String>[];
    Future<void> loadOriginal() async => loads.add('z');
    Future<void> loadAdded() async => loads.add('a');

    // Adding a/counter.dart gives it the short name previously assigned to z/counter.dart.
    String originalName() => added ? 'z/counter' : 'counter';
    web.HTMLElement body() => _parseBody(
      _client(originalName(), buttonId: 'original') + (added ? _client('counter', buttonId: 'added') : ''),
    );

    await _start(
      tester,
      body(),
      ClientOptions(
        clients: () => {
          originalName(): ClientLoader(
            (_) => const _Counter('original', 'Original'),
            loader: loadOriginal,
            libraryId: 'package:site/z/counter.dart',
          ),
          if (added)
            'counter': ClientLoader(
              (_) => const _Counter('added', 'Added'),
              loader: loadAdded,
              libraryId: 'package:site/a/counter.dart',
            ),
        },
      ),
    );
    await _click('original', 'Original: 1');

    added = true;
    Jaspr.invalidateClients();
    await _reload(tester, body());

    expect(_button('original').textContent, 'Original: 1');
    expect(_button('added').textContent, 'Added: 0');
    await _click('added', 'Added: 1');
    await _click('original', 'Original: 2');
    expect(loads, ['z', 'a']);
  });

  testClient('keeps parent state when a reload adds a deferred client in its server child', (tester) async {
    final marker = DomValidator.clientMarkerPrefix;
    web.HTMLElement shellBody({required bool withChild}) => _parseBody(
      '<!--${marker}shell data<{"child":"s${marker}1"}>-->'
      '<div><button id="shell">Server</button>'
      '<!--s${marker}1--><div>${withChild ? _client('added') : ''}</div><!--/s${marker}1--></div>'
      '<!--/${marker}shell-->',
    );

    Future<void> loadAdded() => Future<void>.delayed(Duration.zero);
    var hasAdded = false;
    await _start(
      tester,
      shellBody(withChild: false),
      ClientOptions(
        clients: () => {
          'shell': ClientLoader((params) => _Shell(child: params.mount(params.get<String>('child')))),
          if (hasAdded) 'added': ClientLoader((_) => const _Counter('added', 'Added'), loader: loadAdded),
        },
      ),
    );
    await _click('shell', 'Shell: 1');

    hasAdded = true;
    Jaspr.invalidateClients();
    await _reload(tester, shellBody(withChild: true));

    expect(_button('shell').textContent, 'Shell: 1');
    await _click('added', 'Added: 1');
  });

  testClient('hydrates parent while nested deferred client is still loading', (tester) async {
    final loading = Completer<void>();
    final marker = DomValidator.clientMarkerPrefix;
    final body = _parseBody(
      '<!--${marker}shell data<{"child":"s${marker}1"}>-->'
      '<div><button id="shell">Server</button>'
      '<!--s${marker}1--><div>'
      '<!--${marker}added--><button id="added">Server</button><span id="extra">Extra</span><!--/${marker}added-->'
      '</div><!--/s${marker}1--></div>'
      '<!--/${marker}shell-->',
    );

    await _start(
      tester,
      body,
      ClientOptions(
        clients: () => {
          'shell': ClientLoader((params) => _Shell(child: params.mount(params.get<String>('child')))),
          'added': ClientLoader((_) => const _Counter('added', 'Added'), loader: () => loading.future),
        },
      ),
    );

    // Parent hydrates and is interactive while the nested client's server DOM stays intact.
    await _click('shell', 'Shell: 1');
    expect(_button('added').textContent, 'Server');
    expect(web.document.getElementById('extra'), isNotNull);

    loading.complete();
    await pumpEventQueue();

    expect(web.document.getElementById('extra'), isNull);
    expect(_button('added').textContent, 'Added: 0');
    await _click('added', 'Added: 1');
  });

  testClient('still reloads when a new client fails to load', (tester) async {
    var hasAdded = false;
    await _start(
      tester,
      _body(hasExistingClient: true, hasAddedClient: false),
      ClientOptions(
        clients: () => {
          'existing': ClientLoader((_) => const _Counter('existing', 'Existing')),
          if (hasAdded) 'added': ClientLoader((_) => const _Counter('added', 'Added'), loader: _failToLoad),
        },
      ),
    );
    await _click('existing', 'Existing: 1');

    hasAdded = true;
    Jaspr.invalidateClients();
    await _reload(tester, _body(hasExistingClient: true, hasAddedClient: true));

    // The new body is applied and the existing client keeps its state,
    // while the client that failed to load keeps its server-rendered content.
    expect(_button('added').textContent, 'Server');
    await _click('existing', 'Existing: 2');
  });

  testClient('ignores a stale deferred client load after another reload', (tester) async {
    final loading = Completer<void>();
    await _start(
      tester,
      _parseBody('<p id="page">Current</p>'),
      ClientOptions(
        clients: () => {
          'added': ClientLoader((_) => const _Counter('added', 'Added'), loader: () => loading.future),
        },
      ),
    );

    await _reload(tester, _parseBody('<p id="page">First</p>${_client('added')}'));
    expect(web.document.getElementById('page')!.textContent, 'First');
    expect(_button('added').textContent, 'Server');

    await _reload(tester, _parseBody('<p id="page">Second</p>'));
    loading.complete();
    await pumpEventQueue();

    expect(web.document.getElementById('page')!.textContent, 'Second');
    expect(web.document.getElementById('added'), isNull);
  });

  testClient('reattaches a still-loading deferred client across a body reload and finalizes after it loads', (
    tester,
  ) async {
    final loading = Completer<void>();
    final marker = DomValidator.clientMarkerPrefix;
    web.HTMLElement pageBody(String label) => _parseBody(
      '<p id="page">$label</p>'
      '<!--${marker}added--><button id="added">$label</button><span id="extra">Extra</span><!--/${marker}added-->',
    );

    await _start(
      tester,
      _parseBody('<p id="page">Initial</p>'),
      ClientOptions(
        clients: () => {
          'added': ClientLoader((_) => const _Counter('added', 'Added'), loader: () => loading.future),
        },
      ),
    );

    await _reload(tester, pageBody('First'));
    expect(_button('added').textContent, 'First');
    expect(web.document.getElementById('extra'), isNotNull);

    await _reload(tester, pageBody('Second'));
    expect(_button('added').textContent, 'Second');
    expect(web.document.getElementById('extra'), isNotNull);

    loading.complete();
    await pumpEventQueue();

    expect(web.document.getElementById('extra'), isNull);
    expect(_button('added').textContent, 'Added: 0');
    await _click('added', 'Added: 1');
  });

  for (final hasExistingClient in [false, true]) {
    testClient('reloads new client registrations with existing client: $hasExistingClient', (tester) async {
      var version = 0;
      var initializations = 0;
      final loaded = <String>[];
      // Stand in for the generated `loadLibrary` tear-offs, which are the same for each client.
      final loaders = <String, Future<void> Function()>{};

      final options = ClientOptions(
        initialize: () => initializations++,
        // Stands in for the generated top-level `_$clients` function,
        // whose body hot reload replaces with the current registrations.
        clients: () {
          // Capture each generated factory's version, so retaining old loaders
          // cannot pass the test by observing a changed variable.
          final label = 'Version $version';
          ClientLoader loader(String id) => ClientLoader(
            (_) => _Counter(id, label),
            loader: loaders.putIfAbsent(
              id,
              () => () async {
                await Future<void>.delayed(Duration.zero);
                loaded.add(id);
              },
            ),
          );
          return {
            if (hasExistingClient) 'existing': loader('existing'),
            if (version == 1) 'added': loader('added'),
            if (hasExistingClient) 'unused': loader('unused'),
          };
        },
      );

      await _start(tester, _body(hasExistingClient: hasExistingClient, hasAddedClient: false), options);
      expect(Jaspr.clients.keys, hasExistingClient ? ['existing', 'unused'] : isEmpty);

      if (hasExistingClient) {
        await _click('existing', 'Version 0: 1');
      }

      version = 1;
      expect(Jaspr.clients, isNot(contains('added')));
      Jaspr.invalidateClients();
      expect(loaded, isNot(contains('added')), reason: 'New deferred components should still load on demand.');

      await _reload(tester, _body(hasExistingClient: hasExistingClient, hasAddedClient: true));

      if (hasExistingClient) {
        expect(_button('existing').textContent, 'Version 1: 1');
        await _click('existing', 'Version 1: 2');
      }
      await _click('added', 'Version 1: 1');

      // A later reload also removes obsolete registrations and preserves state.
      version = 2;
      Jaspr.invalidateClients();
      expect(Jaspr.clients, isNot(contains('added')));
      await _reload(tester, _body(hasExistingClient: hasExistingClient, hasAddedClient: false));
      if (hasExistingClient) {
        await _click('existing', 'Version 2: 3');
      }
      // Reloads load only new clients, so existing ones resolve synchronously and keep their state.
      expect(loaded, [if (hasExistingClient) 'existing', 'added']);
      expect(Jaspr.options, same(options));
      expect(initializations, 1);
    });
  }
}

web.HTMLElement _body({required bool hasExistingClient, required bool hasAddedClient}) =>
    _parseBody([if (hasExistingClient) _client('existing'), if (hasAddedClient) _client('added')].join());

/// The server-rendered markup of a client component that renders a button.
String _client(String name, {String? buttonId}) {
  final marker = DomValidator.clientMarkerPrefix;
  return '<!--$marker$name--><button id="${buttonId ?? name}">Server</button><!--/$marker$name-->';
}

web.HTMLElement _parseBody(String html) =>
    web.DOMParser().parseFromString('<body>$html</body>'.toJS, 'text/html').body!;

Future<void> _failToLoad() async => throw StateError('Failed to load the client library.');

/// Starts the client app on [body] with [options].
Future<void> _start(ClientTester tester, web.HTMLElement body, ClientOptions options) async {
  web.document.body!.replaceWith(body);
  Jaspr.initializeApp(options: options);
  tester.pumpComponent(const ClientApp());
  await pumpEventQueue();
}

Future<void> _reload(ClientTester tester, web.HTMLElement body) async {
  await tester.binding.reloadBody(body);
  await pumpEventQueue();
}

web.HTMLButtonElement _button(String id) => web.document.getElementById(id)! as web.HTMLButtonElement;

Future<void> _click(String id, String text) async {
  _button(id).click();
  await pumpEventQueue();
  expect(_button(id).textContent, text);
}

class _Shell extends StatefulComponent {
  const _Shell({required this.child});

  final Component child;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int count = 0;

  @override
  Component build(BuildContext context) => div([
    button(id: 'shell', onClick: () => setState(() => count++), [.text('Shell: $count')]),
    component.child,
  ]);
}

class _Counter extends StatefulComponent {
  const _Counter(this.id, this.label);

  final String id;
  final String label;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int count = 0;

  @override
  Component build(BuildContext context) => button(
    id: component.id,
    onClick: () => setState(() => count++),
    [.text('${component.label}: $count')],
  );
}
