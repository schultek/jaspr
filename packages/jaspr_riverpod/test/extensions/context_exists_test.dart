@TestOn('vm')
library;

import 'package:jaspr/jaspr.dart';
import 'package:jaspr_riverpod/jaspr_riverpod.dart';
import 'package:jaspr_test/jaspr_test.dart';

import '../utils.dart';

void main() {
  group('provider.exists', () {
    testComponents('context.read checks initialization without building the provider', (tester) {
      var builds = 0;
      final provider = Provider((ref) => ++builds);
      tester.pumpComponent(ProviderScope(child: Component.text('child')));
      final context = find.text('child').evaluate().single;

      expect(context.read(provider.exists), isFalse);
      expect(builds, 0);
      expect(context.read(provider), 1);
      expect(context.read(provider.exists), isTrue);
    });

    testComponents('context.watch rebuilds once the provider is initialized', (tester) async {
      final provider = Provider((ref) => 0);
      tester.pumpComponent(
        providerApp((context) {
          return Button(
            label: 'exists: ${context.watch(provider.exists)}',
            onPressed: () {
              context.read(provider);
            },
          );
        }),
      );

      expect(find.text('exists: false'), findsOneComponent);

      await tester.click(find.tag('button'));
      await tester.pump();

      expect(find.text('exists: true'), findsOneComponent);
    });
  });

  group('context.exists', () {
    testComponents('checks initialization without building the provider', (tester) {
      var builds = 0;
      final provider = Provider((ref) => ++builds);
      tester.pumpComponent(ProviderScope(child: Component.text('child')));
      final context = find.text('child').evaluate().single;

      // ignore: deprecated_member_use_from_same_package
      expect(context.exists(provider), isFalse);
      expect(builds, 0);
      expect(context.read(provider), 1);
      // ignore: deprecated_member_use_from_same_package
      expect(context.exists(provider), isTrue);
    });
  });
}
