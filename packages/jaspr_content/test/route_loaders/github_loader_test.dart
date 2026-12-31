import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:test/test.dart';

void main() {
  group('GitHubLoader', () {
    /// The names of the requested files, where `main` is the list of all files.
    late List<String> requests;

    /// The requests to answer with a rate limit error.
    late Set<String> failing;

    setUp(() {
      requests = [];
      failing = {};
    });

    /// Runs [body] with a fake GitHub repository that contains `docs/a.md` and `docs/b.md`.
    Future<void> withGitHub(Future<void> Function() body) {
      final client = MockClient((request) async {
        final name = request.url.pathSegments.last;
        requests.add(name);
        if (failing.contains(name)) return http.Response('{"message":"API rate limit exceeded"}', 403);
        if (name != 'main') return http.Response('Content of $name', 200);
        return http.Response(
          jsonEncode({
            'tree': [
              for (final file in ['a', 'b'])
                {'path': 'docs/$file.md', 'type': 'blob', 'url': 'https://api.github.com/git/blobs/$file'},
            ],
          }),
          200,
        );
      });
      return http.runWithClient(body, () => client);
    }

    final throwsRateLimit = throwsA(
      isA<Exception>().having((e) => '$e', 'message', contains('403 - {"message":"API rate limit exceeded"}')),
    );

    test('fails to load a page that GitHub returns an error for, until it succeeds', () async {
      await withGitHub(() async {
        // Arrange
        failing = {'a'};
        final loader = GitHubLoader('owner/repo');
        await loader.loadRoutes((_) => const PageConfig(), false);
        final source = loader.sources.first;

        // Act & Assert
        await expectLater(source.load(), throwsRateLimit);
        expect(source.page, isNull);

        failing = {};
        await source.load();
        expect(source.page!.content, equals('Content of a'));
      });
    });

    test('loads the list of files again after it failed', () async {
      await withGitHub(() async {
        // Arrange
        failing = {'main'};
        final loader = GitHubLoader('owner/repo');

        // Act & Assert
        await expectLater(loader.loadRoutes((_) => const PageConfig(), false), throwsRateLimit);

        failing = {};
        expect(await loader.loadRoutes((_) => const PageConfig(), false), hasLength(2));
      });
    });

    test('loads only the failed pages again when loading eagerly', () async {
      await withGitHub(() async {
        // Arrange
        failing = {'b'};
        final loader = GitHubLoader('owner/repo');

        // Act & Assert
        await expectLater(loader.loadRoutes((_) => const PageConfig(), true), throwsA(anything));

        failing = {};
        expect(await loader.loadRoutes((_) => const PageConfig(), true), hasLength(2));
        expect(requests, equals(['main', 'a', 'b', 'b']));
      });
    });
  });
}
