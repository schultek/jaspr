@TestOn('vm')
library;

import 'package:jaspr/jaspr.dart';
import 'package:jaspr_test/jaspr_test.dart';

class CountNotification extends Notification {
  const CountNotification(this.count);

  final int count;
}

class OtherNotification extends Notification {
  const OtherNotification();
}

void main() {
  group('NotificationListener', () {
    testComponents('receives notifications of its type from below', (tester) async {
      final received = <int>[];
      late BuildContext childContext;

      tester.pumpComponent(
        NotificationListener<CountNotification>(
          onNotification: (notification) {
            received.add(notification.count);
            return false;
          },
          child: Builder(
            builder: (context) {
              childContext = context;
              return Component.text('child');
            },
          ),
        ),
      );

      const CountNotification(1).dispatch(childContext);
      const OtherNotification().dispatch(childContext);
      const CountNotification(2).dispatch(childContext);

      expect(received, equals([1, 2]));
    });

    testComponents('stops bubbling when the callback returns true', (tester) async {
      final outer = <int>[];
      final inner = <int>[];
      late BuildContext childContext;

      tester.pumpComponent(
        NotificationListener<CountNotification>(
          onNotification: (notification) {
            outer.add(notification.count);
            return false;
          },
          child: NotificationListener<CountNotification>(
            onNotification: (notification) {
              inner.add(notification.count);
              return notification.count.isEven;
            },
            child: Builder(
              builder: (context) {
                childContext = context;
                return Component.text('child');
              },
            ),
          ),
        ),
      );

      const CountNotification(1).dispatch(childContext);
      const CountNotification(2).dispatch(childContext);

      expect(inner, equals([1, 2]));
      expect(outer, equals([1]));
    });
  });
}
