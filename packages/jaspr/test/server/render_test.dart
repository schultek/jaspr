@TestOn('vm')
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';
import 'package:jaspr_test/server_test.dart';

void main() {
  group('render test', () {
    setUpAll(() {
      Jaspr.initializeApp();
    });

    test('renders component with document structure', () async {
      final result = await renderComponent(div(id: 'test', []));

      expect(
        result.body,
        decodedMatches(
          '<!DOCTYPE html>\n'
          '<html><head></head><body><div id="test"></div></body></html>\n'
          '',
        ),
      );
    });

    test('debug documents vary on the reload header and only reloads render the body alone', () async {
      for (final reload in [null, 'false', 'true']) {
        final result = await renderComponent(
          p([.text('Hello')]),
          request: Request('GET', Uri.http('localhost', '/'), headers: {'x-jaspr-reload': ?reload}),
        );
        expect(result.headers['vary'], ['X-Jaspr-Reload']);
        expect(
          result.body,
          decodedMatches(
            reload == 'true'
                ? '<body><p>Hello</p></body>'
                : '<!DOCTYPE html>\n<html><head></head><body><p>Hello</p></body></html>\n',
          ),
        );
      }
    });

    test('preserves existing Vary fields when enabling hot reload', () async {
      for (final (vary, expected) in [
        ('Accept-Language', ['Accept-Language', 'X-Jaspr-Reload']),
        ('Accept-Encoding, x-jaspr-reload', ['Accept-Encoding, x-jaspr-reload']),
        ('*', ['*']),
      ]) {
        final result = await renderComponent(
          Builder(
            builder: (context) {
              context.setHeader('Vary', vary);
              return p([]);
            },
          ),
        );
        expect(result.headers['Vary'], expected);
      }
    });

    test('renders document component', () async {
      final result = await renderComponent(
        Document(
          lang: 'en',
          base: '/app',
          meta: {'keywords': 'test'},
          body: div(id: 'test', []),
        ),
      );

      expect(
        result.body,
        decodedMatches(
          '<!DOCTYPE html>\n'
          '<html lang="en">\n'
          '  <head>\n'
          '    <base href="/app/"/>\n'
          '    <meta charset="utf-8"/>\n'
          '    <!--\$-->\n'
          '    <meta name="viewport" content="width=device-width, initial-scale=1.0"/>\n'
          '    <meta name="keywords" content="test"/>\n'
          '    <!--/-->\n'
          '  </head>\n'
          '  <body><div id="test"></div></body>\n'
          '</html>\n'
          '',
        ),
      );
    });

    test('renders standalone component', () async {
      final result = await renderComponent(div(id: 'test', []), standalone: true);

      expect(result.body, decodedMatches('<div id="test"></div>\n'));
    });

    test('renders component with headers', () async {
      final result = await renderComponent(
        Builder(
          builder: (context) {
            final value = context.headers['x-test'];
            context.setHeader('x-test2', 'xyz');
            return div(id: 'test', [Component.text(value ?? '')]);
          },
        ),
        request: Request('GET', Uri.parse('https://0.0.0.0/'), headers: {'x-test': 'abc'}),
        standalone: true,
      );

      expect(result.statusCode, equals(200));
      expect(result.body, decodedMatches('<div id="test">abc</div>\n'));
      expect(
        result.headers,
        equals({
          'Content-Type': ['text/html'],
          'x-test2': ['xyz'],
        }),
      );
    });

    test('renders component with cookies', () async {
      final result = await renderComponent(
        Builder(
          builder: (context) {
            final value = context.cookies['test'];
            context.setCookie('test2', 'xyz');
            return div(id: 'test', [Component.text(value ?? '')]);
          },
        ),
        request: Request('GET', Uri.parse('https://0.0.0.0/'), headers: {'cookie': 'test=abc'}),
        standalone: true,
      );

      expect(result.statusCode, equals(200));
      expect(result.body, decodedMatches('<div id="test">abc</div>\n'));
      expect(
        result.headers,
        equals({
          'Content-Type': ['text/html'],
          'set-cookie': ['test2=xyz; HttpOnly'],
        }),
      );
    });

    test('renders custom text responses', () async {
      final result = await renderComponent(
        Builder(
          builder: (context) {
            final value = context.cookies['test'];
            context.setStatusCode(201, responseBody: 'custom');
            return div(id: 'test', [Component.text(value ?? '')]);
          },
        ),
        request: Request('GET', Uri.parse('https://0.0.0.0/'), headers: {'cookie': 'test=abc'}),
        standalone: true,
      );

      expect(result.statusCode, equals(201));
      expect(result.body, decodedMatches('custom'));
    });

    test('renders custom binary responses', () async {
      final result = await renderComponent(
        Builder(
          builder: (context) {
            final value = context.cookies['test'];
            context.setStatusCode(201, responseBody: Uint8List.fromList([1, 2, 3]));
            return div(id: 'test', [Component.text(value ?? '')]);
          },
        ),
        request: Request('GET', Uri.parse('https://0.0.0.0/'), headers: {'cookie': 'test=abc'}),
        standalone: true,
      );

      expect(result.statusCode, equals(201));
      expect(result.body, equals([1, 2, 3]));
    });

    test('converts a render result to shelf with its status, bytes, and repeated headers', () async {
      final result = ResponseLike(
        statusCode: 201,
        body: Uint8List.fromList([0, 255]),
        headers: {
          'Set-Cookie': ['a=1', 'b=2'],
        },
      );

      final response = result.toShelf();
      expect(response.statusCode, 201);
      expect(await response.read().expand((chunk) => chunk).toList(), [0, 255]);
      expect(response.headersAll['set-cookie'], ['a=1', 'b=2']);
    });

    test('forbids rendering custom objects', () async {
      await renderComponent(
        Builder(
          builder: (context) {
            final value = context.cookies['test'];
            expect(() => context.setStatusCode(201, responseBody: DateTime.now()), throwsArgumentError);
            return div(id: 'test', [Component.text(value ?? '')]);
          },
        ),
        request: Request('GET', Uri.parse('https://0.0.0.0/'), headers: {'cookie': 'test=abc'}),
        standalone: true,
      );
    });
  });
}

TypeMatcher<List<int>> decodedMatches(dynamic string) {
  return isA<List<int>>().having((e) => utf8.decode(e), 'decoded', string);
}
