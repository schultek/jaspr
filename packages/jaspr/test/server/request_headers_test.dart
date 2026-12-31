@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';

import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';
import 'package:test/test.dart';

/// Creates a binding for a request to `/` with [headers].
ServerAppBinding bindingWith(Map<String, List<String>> headers) => ServerAppBinding(
  RequestLike(url: '/', basePath: '/', headers: headers),
  loadFile: (_) async => null,
);

/// Renders [app] with a binding over [headers] and returns the body.
Future<String> renderWith(Map<String, List<String>> headers, Component app) async {
  final binding = bindingWith(headers);
  binding.initializeOptions(ServerOptions());
  binding.attachRootComponent(app);
  return utf8.decode(await binding.render(standalone: true)).trim();
}

/// Builds [read] with the current [BuildContext] and renders its result as text.
Component reading(String Function(BuildContext context) read) => Builder(builder: (context) => text(read(context)));

void main() {
  group('a binding over a header map', () {
    const headers = {
      'Accept': ['text/html', 'application/json'],
      'X-Custom': ['one'],
      'Cookie': ['a=1; b=2', 'c=3'],
    };

    test('joins repeated values in context.headers.', () async {
      expect(await renderWith(headers, reading((c) => c.headers['accept']!)), 'text/html,application/json');
    });

    test('joins repeated cookie values with semicolons in context.headers.', () async {
      expect(await renderWith(headers, reading((c) => c.headers['cookie']!)), 'a=1; b=2; c=3');
    });

    test('looks up context.headers case-insensitively.', () async {
      expect(await renderWith(headers, reading((c) => c.headers['x-CUSTOM']!)), 'one');
    });

    test('lists every value in context.headersAll.', () async {
      expect(
        await renderWith(headers, reading((c) => c.headersAll['accept']!.join('|'))),
        'text/html|application/json',
      );
    });

    test('keeps a read-only snapshot of the header map and its lists.', () {
      final values = ['one', 'two'];
      final source = {'X-Custom': values};
      final binding = bindingWith(source);
      final headersAll = binding.request.headersAll;

      source.clear();
      values.clear();
      expect(headersAll['x-custom'], ['one', 'two']);
      expect(binding.request.headers['x-custom'], 'one,two');
      expect(() => headersAll.clear(), throwsUnsupportedError);
      expect(() => headersAll['x-custom']!.clear(), throwsUnsupportedError);
      expect(() => binding.request.headers.clear(), throwsUnsupportedError);
    });

    test('skips empty lists and keeps the last nonempty entry for each header name.', () {
      final source = {
        'Accept': ['first'],
        'ACCEPT': ['last'],
        'accept': <String>[],
        'Missing': <String>[],
        'Empty': [''],
      };
      final binding = bindingWith(source);
      expect(binding.request.headersAll['accept'], ['last']);
      expect(binding.request.headers.containsKey('missing'), isFalse);
      expect(binding.request.headers['empty'], '');
    });

    test('parses context.cookies from the cookie header.', () async {
      expect(
        await renderWith(headers, reading((c) => c.cookies.entries.join(','))),
        'MapEntry(a: 1),MapEntry(b: 2),MapEntry(c: 3)',
      );
    });

    test('reads cookies that browsers accept but dart:io rejects.', () {
      final binding = bindingWith({
        'Cookie': ['json={"a":1}; spaces=a b, c; empty=; padded=a=b==; no-equals; =no-name; last=1'],
      });
      expect(binding.cookies, {'json': '{"a":1}', 'spaces': 'a b, c', 'empty': '', 'padded': 'a=b==', 'last': '1'});
    });

    test('skips cookies with control or non-ASCII characters.', () {
      final binding = bindingWith({
        'Cookie': [
          '\u00a0__Host-id=1; __Host-id\u0085=2; control=a\x01b; tab=a\tb; line=a\r\nb; accent=\u00e9; last=1',
        ],
      });
      expect(binding.cookies, {'last': '1'});
    });

    test('has no cookies without a cookie header.', () async {
      expect(await renderWith(const {}, reading((c) => '${c.cookies.length}')), '0');
    });
  });

  group('a shelf request', () {
    test('keeps the mount path separate from the page path and query.', () {
      final request = Request('GET', Uri.parse('https://example.com/app/page?q=one')).change(path: 'app');
      final renderRequest = RequestLike.fromShelf(request);
      expect(renderRequest.basePath, '/app/');
      expect(renderRequest.url, '/page?q=one');
    });

    test('reaches context.headers through renderComponent.', () async {
      Jaspr.initializeApp();
      final request = Request('GET', Uri.parse('http://localhost/'), headers: {'X-Custom': 'shelf'});
      final result = await renderComponent(reading((c) => c.headers['x-custom']!), request: request, standalone: true);
      expect(utf8.decode(result.body).trim(), 'shelf');
    });

    test('reaches context.headers, when rendering in an isolate.', () async {
      Jaspr.initializeApp(useIsolates: true);
      addTearDown(Jaspr.initializeApp);
      final request = Request('GET', Uri.parse('http://localhost/'), headers: {'X-Custom': 'isolate'});
      final result = await renderComponent(reading((c) => c.headers['x-custom']!), request: request, standalone: true);
      expect(utf8.decode(result.body).trim(), 'isolate');
    });
  });
}
