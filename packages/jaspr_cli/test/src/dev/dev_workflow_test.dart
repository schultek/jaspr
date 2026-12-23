import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:build_daemon/data/build_status.dart';
import 'package:dwds/data/connect_request.dart';
import 'package:dwds/dwds.dart';
import 'package:jaspr_cli/src/command_runner.dart';
import 'package:jaspr_cli/src/commands/serve_command.dart';
import 'package:jaspr_cli/src/dev/dev_workflow.dart';
import 'package:jaspr_cli/src/dev/server_runner.dart';
import 'package:jaspr_cli/src/project.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';
import 'package:vm_service/vm_service.dart' as vm;

import '../fakes/fake_build_daemon.dart';
import '../fakes/fake_io.dart';
import '../fakes/fake_project.dart';
import '../fakes/fake_socket.dart';

const String _reloadHtmlCall = 'ext.jaspr.reload_html';

/// Expected RPCs in client mode.
/// Other modes follow these with `_reloadHtmlCall`.
const List<String> _reloadCalls = [
  'getVM',
  'reloadSources',
  'ext.jaspr.reassemble',
];

const List<String> _restartCalls = [
  'hotRestart',
];

/// The extension of the Jaspr client that reloads the page.
/// Used unless DWDS can reload the page itself, as it does when it debugs Chrome.
const String _refreshCall = 'ext.jaspr.reload_page';

void main() {
  for (final attachSucceeds in [false, true]) {
    test('disposing during debugger attachment skips app startup (attach succeeds: $attachSucceeds)', () async {
      await _withWorkflow(null, (fixture) async {
        final browser = _Browser('closing');
        final attaching = Completer<void>();
        final attached = Completer<DebugConnection>();
        when(() => fixture.dwds.debugConnection(browser.app)).thenAnswer((_) {
          attaching.complete();
          return attached.future;
        });
        fixture.apps.add(browser.app);
        await attaching.future;
        fixture.workflow.clients.stop();
        if (attachSucceeds) {
          attached.complete(browser.debug);
        } else {
          attached.completeError(StateError('Debugger disconnected'));
        }
        await pumpEventQueue();
        verifyNever(() => browser.app.runMain());
        if (attachSucceeds) verify(() => browser.debug.close()).called(1);
      });
    });
  }

  test('disposing while connecting to the VM service skips app startup', () async {
    await _withWorkflow(null, (fixture) async {
      final browser = _Browser('closing');
      when(() => fixture.dwds.debugConnection(browser.app)).thenAnswer((_) async => browser.debug);
      final connecting = Completer<void>();
      final connected = Completer<Socket>();
      when(() => fixture.io.sockets.connect('localhost', 9000)).thenAnswer((_) {
        connecting.complete();
        return connected.future;
      });
      fixture.apps.add(browser.app);
      await connecting.future;
      fixture.workflow.clients.stop();
      verify(() => browser.debug.close()).called(1);

      // The VM service connection that finishes after disposal is closed again.
      final socket = FakeSocket(InternetAddress.loopbackIPv4, 0);
      final pendingVmServiceSocket = fixture.io.upgradeToReverseWebSocket(socket);
      connected.complete(socket);
      final vmServiceSocket = await pendingVmServiceSocket;
      await vmServiceSocket.drain<void>().timeout(const Duration(seconds: 5));
      await pumpEventQueue();
      verifyNever(() => browser.app.runMain());
    });
  });

  test('uses the DevTools URI from the second client while the first debugger is attaching', () async {
    await _withWorkflow(null, (fixture) async {
      final first = _Browser('first');
      final attaching = Completer<void>();
      final attached = Completer<DebugConnection>();
      when(() => fixture.dwds.debugConnection(first.app)).thenAnswer((_) {
        attaching.complete();
        return attached.future;
      });
      fixture.apps.add(first.app);
      await attaching.future;

      try {
        await fixture.connectBrowser('second');
        expect(fixture.workflow.clients.getConnection('first')!.devToolsUri, isNull);
        expect(fixture.workflow.clientDevToolsUri, _Browser.devToolsUri);
      } finally {
        fixture.workflow.clients.stop();
        attached.complete(first.debug);
        await pumpEventQueue();
      }
    });
  });

  test('reconnects the same app ID after VM service setup fails and the browser disconnects', () async {
    await _withWorkflow(null, (fixture) async {
      final browser = _Browser('reconnecting');
      when(() => fixture.dwds.debugConnection(browser.app)).thenAnswer((_) async => browser.debug);
      // Deliver the error after the HTTP client starts waiting for the socket.
      when(() => fixture.io.sockets.connect('localhost', 9000)).thenAnswer(
        (_) => Future<Socket>(() => throw const SocketException('VM service unavailable')),
      );
      fixture.apps.add(browser.app);
      await browser.started.future;
      verify(() => fixture.io.sockets.connect('localhost', 9000)).called(1);
      expect(fixture.workflow.clients.getConnection('reconnecting'), isNotNull);

      await browser.disconnect();
      expect(fixture.workflow.clients.getConnection('reconnecting'), isNull);
      final reconnected = await fixture.connectBrowser('reconnecting');
      verify(() => fixture.dwds.debugConnection(reconnected.app)).called(1);
    });
  });

  for (final mode in JasprMode.values) {
    for (final (auto, shortcut, failingRpc, baseCalls) in [
      ('reload', null, 'getVM', _reloadCalls),
      ('reload', null, 'reloadSources', _reloadCalls),
      ('restart', null, 'hotRestart', _restartCalls),
      (null, 'r', 'reloadSources', _reloadCalls),
      (null, 'R', 'hotRestart', _restartCalls),
    ]) {
      final trigger = shortcut == null ? 'automatic $auto' : 'keyboard $shortcut';
      final expectedCalls = [...baseCalls, if (mode != JasprMode.client) _reloadHtmlCall];
      test('$trigger survives a browser disconnect during $failingRpc in ${mode.name} mode', () async {
        await _withWorkflow(auto, mode: mode, (fixture) async {
          Future<void> update({String? warning}) =>
              fixture.update(expectedCalls.last, shortcut: shortcut, warning: warning);

          final closing = await fixture.connectBrowser('closing');
          final healthy = await fixture.connectBrowser('healthy');

          // Establish that both browsers were connected and receiving updates.
          await update();
          expect(closing.calls, expectedCalls);
          expect(healthy.calls, expectedCalls);
          closing.calls.clear();
          healthy.calls.clear();

          // An in-flight VM request can fail before DWDS reports `onDone`.
          closing.failingRpc = failingRpc;
          await update(warning: 'client closing: Bad state: VM service disconnected');
          expect(closing.calls, expectedCalls.take(expectedCalls.indexOf(failingRpc) + 1).toList());
          expect(healthy.calls, expectedCalls);
          expect(fixture.workflow.isShuttingDown, isFalse);

          // Complete disconnect cleanup and reconnect the app.
          // The next update must still reach both clients
          // through the original build listener.
          await closing.disconnect();
          expect(fixture.workflow.clients.getConnection('closing'), isNull);
          final reconnected = await fixture.connectBrowser('closing');
          healthy.calls.clear();
          await update();
          expect(healthy.calls, expectedCalls);
          expect(reconnected.calls, expectedCalls);
        });
      });
    }
  }

  for (final (action, Future<void> Function(DevWorkflow) runUpdate, firstRpc, expectedCalls) in [
    ('reload', (DevWorkflow w) => w.reloadClients(), 'getVM', _reloadCalls),
    ('restart', (DevWorkflow w) => w.restartClients(incremental: true), 'hotRestart', _restartCalls),
    ('refresh', (DevWorkflow w) => w.refreshClients(), _refreshCall, [_refreshCall]),
  ]) {
    test('$action tolerates browsers connecting and disconnecting during an update', () async {
      await _withWorkflow(null, (fixture) async {
        final first = await fixture.connectBrowser('first');
        final closing = await fixture.connectBrowser('closing');

        Future<void> update() => runUpdate(fixture.workflow);

        await update();
        expect(first.calls, expectedCalls);
        expect(closing.calls, expectedCalls);
        first.calls.clear();
        closing.calls.clear();

        final entered = Completer<void>();
        final resume = Completer<void>();
        first.beforeRpc = (method) async {
          if (method == firstRpc) {
            entered.complete();
            await resume.future;
          }
        };
        final pendingUpdate = update();
        await entered.future;
        late final _Browser added;
        try {
          await closing.disconnect();
          expect(fixture.workflow.clients.getConnection('closing'), isNull);
          added = await fixture.connectBrowser('added');
        } finally {
          resume.complete();
        }
        await pendingUpdate;
        expect(first.calls, expectedCalls);
        expect(closing.calls, isEmpty, reason: 'A disposed connection in the snapshot should be skipped.');
        expect(added.calls, isEmpty, reason: 'New connections participate in the next update.');

        first.beforeRpc = null;
        first.calls.clear();
        await update();
        expect(first.calls, expectedCalls);
        expect(added.calls, expectedCalls);
      });
    });
  }

  for (final (action, Future<void> Function(DevWorkflow) runUpdate, hangingRpc, expectedCalls) in [
    ('reload', (DevWorkflow w) => w.reloadClients(), 'reloadSources', _reloadCalls),
    ('restart', (DevWorkflow w) => w.restartClients(incremental: true), 'hotRestart', _restartCalls),
    ('refresh', (DevWorkflow w) => w.refreshClients(), _refreshCall, [_refreshCall]),
  ]) {
    test('$action skips a browser that stops responding', () async {
      await _withWorkflow(null, (fixture) async {
        fixture.workflow.clients.callTimeout = const Duration(milliseconds: 100);
        final hanging = await fixture.connectBrowser('hanging');
        final healthy = await fixture.connectBrowser('healthy');

        // Fails instead of hanging when an unresponsive browser blocks the update.
        Future<void> update() => runUpdate(fixture.workflow).timeout(const Duration(seconds: 5));

        // The browser never answers, e.g. a phone with the screen turned off.
        final respond = Completer<void>();
        hanging.beforeRpc = (method) async {
          if (method == hangingRpc) await respond.future;
        };

        await update();
        expect(hanging.calls, expectedCalls.take(expectedCalls.indexOf(hangingRpc) + 1).toList());
        expect(healthy.calls, expectedCalls);
        await expectLater(
          fixture.io.stdout.queue,
          emitsWithTimeout(emitsThrough(contains('Client hanging did not respond'))),
        );

        // Following updates skip the browser without waiting for it again.
        hanging.calls.clear();
        healthy.calls.clear();
        await update();
        expect(hanging.calls, isEmpty);
        expect(healthy.calls, expectedCalls);

        // Once the pending call completes, the browser catches up on the update it was skipped for.
        respond.complete();
        await pumpEventQueue();
        await expectLater(
          fixture.io.stdout.queue,
          emitsWithTimeout(
            emitsThrough(contains('Client hanging is responding again, catching up on the missed $action.')),
          ),
        );
        expect(hanging.calls, expectedCalls);
        expect(healthy.calls, expectedCalls, reason: 'Other browsers are not updated again.');

        // Afterwards it takes part in updates again.
        hanging.beforeRpc = null;
        hanging.calls.clear();
        healthy.calls.clear();
        await update();
        expect(hanging.calls, expectedCalls);
        expect(healthy.calls, expectedCalls);
      });
    });
  }

  test('delivers missed stylesheets once a browser responds again', () async {
    await _withWorkflow(null, (fixture) async {
      fixture.workflow.clients.callTimeout = const Duration(milliseconds: 100);
      final hanging = await fixture.connectBrowser('hanging');
      final respond = Completer<void>();
      hanging.beforeRpc = (method) async {
        if (method == 'reloadSources') await respond.future;
      };

      await fixture.workflow.reloadClients().timeout(const Duration(seconds: 5));
      final connection = fixture.workflow.clients.getConnection('hanging')!;
      expect(await connection.reloadStylesheets(['main.css']), isNull, reason: 'The browser is skipped.');
      expect(hanging.calls, isNot(contains('ext.jaspr.reload_stylesheets')));

      hanging.beforeRpc = null;
      respond.complete();
      await pumpEventQueue();
      expect(hanging.calls, contains('ext.jaspr.reload_stylesheets'));
      verify(
        () => hanging.service.callServiceExtension(
          'ext.jaspr.reload_stylesheets',
          args: {
            'urls': jsonEncode(['main.css']),
          },
        ),
      ).called(1);
    });
  });

  for (final (action, Future<void> Function(DevWorkflow) runUpdate, hangingRpc, expectedCalls) in [
    ('reload', (DevWorkflow w) => w.reloadClients(), 'reloadSources', [..._reloadCalls, _reloadHtmlCall]),
    ('restart', (DevWorkflow w) => w.restartClients(incremental: true), 'hotRestart', ['hotRestart', _reloadHtmlCall]),
  ]) {
    test('$action is repeated for a browser that responds again after it timed out', () async {
      await _withWorkflow(null, mode: JasprMode.server, (fixture) async {
        fixture.workflow.clients.callTimeout = const Duration(milliseconds: 100);
        final hanging = await fixture.connectBrowser('hanging');
        final respond = Completer<void>();
        hanging.beforeRpc = (method) async {
          if (method == hangingRpc) await respond.future;
        };

        // The calls after the one that timed out are skipped.
        await runUpdate(fixture.workflow).timeout(const Duration(seconds: 5));
        expect(hanging.calls, expectedCalls.take(expectedCalls.indexOf(hangingRpc) + 1).toList());

        // No further update is needed for the browser to get them.
        hanging.calls.clear();
        respond.complete();
        await pumpEventQueue();
        expect(hanging.calls, expectedCalls);
        await expectLater(
          fixture.io.stdout.queue,
          emitsWithTimeout(
            emitsThrough(contains('Client hanging is responding again, catching up on the missed $action.')),
          ),
        );
      });
    });
  }

  test('refresh is not repeated for a browser that responds again after it timed out', () async {
    await _withWorkflow(null, (fixture) async {
      fixture.workflow.clients.callTimeout = const Duration(milliseconds: 100);
      final hanging = await fixture.connectBrowser('hanging');
      final respond = Completer<void>();
      hanging.beforeRpc = (method) async {
        if (method == _refreshCall) await respond.future;
      };

      await fixture.workflow.refreshClients().timeout(const Duration(seconds: 5));
      expect(hanging.calls, [_refreshCall]);

      // The page reloads once the pending call gets through.
      respond.complete();
      await pumpEventQueue();
      expect(hanging.calls, [_refreshCall]);
      await expectLater(
        fixture.io.stdout.queue,
        emitsWithTimeout(emitsThrough(endsWith('Client hanging is responding again.'))),
      );
    });
  });

  test('catches up with the most extensive update a browser missed', () async {
    await _withWorkflow(null, (fixture) async {
      fixture.workflow.clients.callTimeout = const Duration(milliseconds: 100);
      final hanging = await fixture.connectBrowser('hanging');
      final respond = Completer<void>();
      hanging.beforeRpc = (method) async {
        if (method == 'reloadSources') await respond.future;
      };

      await fixture.workflow.reloadClients().timeout(const Duration(seconds: 5));
      await fixture.workflow.restartClients(incremental: true).timeout(const Duration(seconds: 5));
      await fixture.workflow.reloadClients().timeout(const Duration(seconds: 5));

      hanging.calls.clear();
      respond.complete();
      await pumpEventQueue();
      expect(hanging.calls, _restartCalls);
    });
  });

  test('includes an update the catch-up could not apply in the next update', () async {
    await _withWorkflow(null, (fixture) async {
      fixture.workflow.clients.callTimeout = const Duration(milliseconds: 100);
      final hanging = await fixture.connectBrowser('hanging');
      final respond = Completer<void>();
      hanging.beforeRpc = (method) async {
        if (method == 'reloadSources') await respond.future;
      };

      await fixture.workflow.reloadClients().timeout(const Duration(seconds: 5));
      await fixture.workflow.restartClients(incremental: true).timeout(const Duration(seconds: 5));

      // The browser responds again, but the restart it missed fails.
      hanging.failingRpc = 'hotRestart';
      hanging.calls.clear();
      respond.complete();
      await pumpEventQueue();
      expect(hanging.calls, _restartCalls);
      await expectLater(
        fixture.io.stdout.queue,
        emitsWithTimeout(emitsThrough(contains('Catching up failed for client hanging'))),
      );

      // The next update is a reload, which must not replace the restart.
      hanging.failingRpc = null;
      hanging.beforeRpc = null;
      hanging.calls.clear();
      await fixture.workflow.reloadClients();
      expect(hanging.calls, _restartCalls);

      // Afterwards updates are applied as usual.
      hanging.calls.clear();
      await fixture.workflow.reloadClients();
      expect(hanging.calls, _reloadCalls);
    });
  });

  test('keeps an update the catch-up could not apply until an update applies it', () async {
    await _withWorkflow(null, (fixture) async {
      final browser = await _connectBrowserOwingRestart(fixture);

      // The restart fails again as part of the next update, without timing out.
      await fixture.workflow.reloadClients();
      expect(browser.calls, _restartCalls);
      await expectLater(
        fixture.io.stdout.queue,
        emitsWithTimeout(emitsThrough(contains('Hot reload failed for client hanging'))),
      );

      // The reload after that must still not replace the restart.
      browser.failingRpc = null;
      browser.calls.clear();
      await fixture.workflow.reloadClients();
      expect(browser.calls, _restartCalls);

      // Afterwards updates are applied as usual.
      browser.calls.clear();
      await fixture.workflow.reloadClients();
      expect(browser.calls, _reloadCalls);
    });
  });

  test('drops an update the catch-up could not apply when no browser tab is left', () async {
    await _withWorkflow(null, (fixture) async {
      final browser = await _connectBrowserOwingRestart(fixture);
      browser.failingRpc = null;

      // The tab was closed, but DWDS keeps the debug connection.
      when(
        () => browser.service.callServiceExtension('hotRestart', args: any(named: 'args')),
      ).thenThrow(vm.RPCError('hotRestart', 109, 'Hot restart failed: No clients available.'));
      await fixture.workflow.reloadClients();

      // The next tab loads the current build, so it only needs the reload.
      when(() => browser.service.callServiceExtension('hotRestart', args: any(named: 'args'))).thenAnswer((_) async {
        await browser._rpc('hotRestart');
        return vm.Success();
      });
      browser.calls.clear();
      await fixture.workflow.reloadClients();
      expect(browser.calls, _reloadCalls);
    });
  });

  test('drops a missed update when no browser tab is left for the catch-up', () async {
    await _withWorkflow(null, (fixture) async {
      fixture.workflow.clients.callTimeout = const Duration(milliseconds: 100);
      final browser = await fixture.connectBrowser('hanging');
      final respond = Completer<void>();
      browser.beforeRpc = (method) async {
        if (method == 'reloadSources') await respond.future;
      };
      await fixture.workflow.reloadClients().timeout(const Duration(seconds: 5));
      await fixture.workflow.restartClients(incremental: true).timeout(const Duration(seconds: 5));

      // The tab is closed before the catch-up, but DWDS keeps the debug connection.
      when(
        () => browser.service.callServiceExtension('hotRestart', args: any(named: 'args')),
      ).thenThrow(vm.RPCError('hotRestart', 109, 'Hot restart failed: No clients available.'));
      browser.beforeRpc = null;
      respond.complete();
      await pumpEventQueue();
      await expectLater(
        fixture.io.stdout.queue,
        emitsWithTimeout(emitsThrough(contains('Skipped the update, no browser tab is connected.'))),
      );

      // The next tab loads the current build, so it only needs the reload.
      when(() => browser.service.callServiceExtension('hotRestart', args: any(named: 'args'))).thenAnswer((_) async {
        await browser._rpc('hotRestart');
        return vm.Success();
      });
      browser.calls.clear();
      await fixture.workflow.reloadClients();
      expect(browser.calls, _reloadCalls);
    });
  });

  test('keeps stylesheets the catch-up could not deliver for the next stylesheet reload', () async {
    await _withWorkflow(null, (fixture) async {
      fixture.workflow.clients.callTimeout = const Duration(milliseconds: 100);
      final hanging = await fixture.connectBrowser('hanging');
      final respond = Completer<void>();
      hanging.beforeRpc = (method) async {
        if (method == 'reloadSources') await respond.future;
      };

      await fixture.workflow.reloadClients().timeout(const Duration(seconds: 5));
      final connection = fixture.workflow.clients.getConnection('hanging')!;
      expect(await connection.reloadStylesheets(['main.css']), isNull, reason: 'The browser is skipped.');

      // The browser responds again, but every attempt to deliver the stylesheet fails.
      const stylesheetCall = 'ext.jaspr.reload_stylesheets';
      hanging.failingRpc = stylesheetCall;
      hanging.beforeRpc = null;
      hanging.calls.clear();
      respond.complete();
      while (hanging.calls.where((call) => call == stylesheetCall).length < 5) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      // The catch-up ends after the pause that follows the last attempt.
      await Future<void>.delayed(const Duration(milliseconds: 300));

      hanging.failingRpc = null;
      expect(await connection.reloadStylesheets(['other.css']), isNotNull);
      verify(
        () => hanging.service.callServiceExtension(
          stylesheetCall,
          args: {
            'urls': jsonEncode(['main.css', 'other.css']),
          },
        ),
      ).called(1);
    });
  });

  test('single calls reach a browser and skip it once it stopped responding', () async {
    await _withWorkflow(null, (fixture) async {
      fixture.workflow.clients.callTimeout = const Duration(milliseconds: 100);
      final browser = await fixture.connectBrowser('browser');
      final connection = fixture.workflow.clients.getConnection('browser')!;

      expect(await connection.restart(), isNotNull);
      expect(await connection.reassemble(), isNotNull);
      expect(await connection.reloadHtml('/about'), isNotNull);
      expect(browser.calls, ['hotRestart', 'ext.jaspr.reassemble', _reloadHtmlCall]);

      final respond = Completer<void>();
      browser.beforeRpc = (method) async {
        if (method == 'reloadSources') await respond.future;
      };
      await fixture.workflow.reloadClients().timeout(const Duration(seconds: 5));
      browser.calls.clear();
      expect(await connection.restart(), isNull);
      expect(await connection.reassemble(), isNull);
      expect(await connection.reloadHtml('/about'), isNull);
      expect(browser.calls, isEmpty);

      respond.complete();
      await pumpEventQueue();
    });
  });

  // A background tab throttled by the browser still answers, but may take
  // longer than the timeout for every call.
  test('catches up a browser that responds slower than the timeout', () async {
    await _withWorkflow(null, mode: JasprMode.server, (fixture) async {
      const timeout = Duration(milliseconds: 100);
      fixture.workflow.clients.callTimeout = timeout;
      final slow = await fixture.connectBrowser('slow');
      slow.beforeRpc = (_) => Future<void>.delayed(timeout * 1.5);

      await fixture.workflow.reloadClients().timeout(const Duration(seconds: 5));
      expect(slow.calls, ['getVM']);
      await expectLater(
        fixture.io.stdout.queue,
        emitsWithTimeout(emitsThrough(contains('Client slow did not respond'))),
      );

      // The hot reload that timed out finishes first, then the whole reload is repeated.
      const caughtUpCalls = ['getVM', 'reloadSources', ..._reloadCalls, _reloadHtmlCall];
      await slow.completedRpcs.stream.firstWhere((method) => method == _reloadHtmlCall);
      expect(slow.calls, caughtUpCalls);

      // It is up to date now, so it isn't updated or reported as unresponsive again.
      await Future<void>.delayed(timeout * 3);
      expect(slow.calls, caughtUpCalls);
      slow.beforeRpc = null;
      slow.calls.clear();
      await fixture.workflow.reloadClients();
      expect(slow.calls, [..._reloadCalls, _reloadHtmlCall]);
    });
  });

  test('updates skip a browser that is catching up and are applied afterwards', () async {
    await _withWorkflow(null, (fixture) async {
      fixture.workflow.clients.callTimeout = const Duration(milliseconds: 100);
      final hanging = await fixture.connectBrowser('hanging');
      final healthy = await fixture.connectBrowser('healthy');
      final respond = Completer<void>();
      hanging.beforeRpc = (method) async {
        if (method == 'reloadSources') await respond.future;
      };

      // Fails instead of hanging when the update waits for the catch-up.
      Future<void> update() => fixture.workflow.reloadClients().timeout(const Duration(seconds: 5));
      await update();

      // The browser responds again, but its catch-up takes a while.
      final resume = Completer<void>();
      hanging.beforeRpc = (method) async {
        if (method == 'ext.jaspr.reassemble') await resume.future;
      };
      hanging.calls.clear();
      healthy.calls.clear();
      respond.complete();
      await pumpEventQueue();
      expect(hanging.calls, _reloadCalls);

      await update();
      expect(healthy.calls, _reloadCalls);
      expect(hanging.calls, _reloadCalls, reason: 'The update should not overlap with the catch-up.');
      final connection = fixture.workflow.clients.getConnection('hanging')!;
      expect(await connection.reloadStylesheets(['main.css']), isNull, reason: 'The browser is skipped.');

      hanging.beforeRpc = null;
      hanging.calls.clear();
      resume.complete();
      await pumpEventQueue();
      expect(hanging.calls, [..._reloadCalls, 'ext.jaspr.reload_stylesheets']);
    });
  });

  for (final (action, Future<void> Function(DevWorkflow) runUpdate, expectedCalls) in [
    ('reload', (DevWorkflow w) => w.reloadClients(), [..._reloadCalls, _reloadHtmlCall]),
    ('restart', (DevWorkflow w) => w.restartClients(), [..._restartCalls, _reloadHtmlCall]),
    ('refresh', (DevWorkflow w) => w.refreshClients(), [_refreshCall]),
  ]) {
    test('$action waits for the server to reload before updating browsers', () async {
      await _withWorkflow(null, mode: JasprMode.server, (fixture) async {
        final browser = await fixture.connectBrowser('browser');
        final serverReload = Completer<bool>();
        final server = _Server();
        when(() => server.reload()).thenAnswer((_) => serverReload.future);
        when(() => server.stop()).thenAnswer((_) async {});
        fixture.workflow.server = server;

        final pendingUpdate = runUpdate(fixture.workflow);
        await pumpEventQueue();
        verify(() => server.reload()).called(1);
        expect(browser.calls, isEmpty, reason: 'Browsers should wait for the server to finish reloading.');

        serverReload.complete(true);
        await pendingUpdate;
        expect(browser.calls, expectedCalls);
      });
    });
  }

  test(
    'connects the browser tabs to DWDS with web sockets, so that a closed tab no longer counts as a client',
    () async {
      await _withWorkflow('reload', (fixture) async {
        // With server-sent events, DWDS keeps a tab that is gone for 3000 days
        // and sends it every hot reload, which then times out for all tabs.
        expect(fixture.workflow.debugSettings.useSseForInjectedClient, isFalse);
      });
    },
  );

  for (final (action, Future<void> Function(DevWorkflow) runUpdate, state, void Function(_Browser) closeTab) in [
    (
      'reload',
      (DevWorkflow w) => w.reloadClients(),
      'has no isolate left',
      (_Browser browser) => when(() => browser.service.getVM()).thenAnswer((_) async {
        return vm.VM(isolates: <vm.IsolateRef>[]);
      }),
    ),
    (
      'reload',
      (DevWorkflow w) => w.reloadClients(),
      'has no clients left',
      (_Browser browser) => when(
        () => browser.service.reloadSources(any()),
      ).thenThrow(vm.RPCError('reloadSources', 109, 'Hot reload failed: No clients available.')),
    ),
    (
      'restart',
      (DevWorkflow w) => w.restartClients(incremental: true),
      'has no clients left',
      (_Browser browser) => when(
        () => browser.service.callServiceExtension('hotRestart', args: any(named: 'args')),
      ).thenThrow(vm.RPCError('hotRestart', 109, 'Hot restart failed: No clients available.')),
    ),
  ]) {
    test('$action does not warn while no browser tab is open and DWDS $state', () async {
      await _withWorkflow(null, (fixture) async {
        final browser = await fixture.connectBrowser('browser');
        // The tab was closed, but DWDS keeps the debug connection.
        closeTab(browser);

        await runUpdate(fixture.workflow);
        fixture.buildDaemon.sendMessage(
          BuildResults((b) {
            b.results.add(
              DefaultBuildResult((b) {
                b.target = 'web';
                b.status = BuildStatus.started;
              }),
            );
          }),
        );
        await expectLater(
          fixture.io.stdout.queue,
          emitsWithTimeout(
            emitsInOrder([
              emitsThrough(
                allOf(contains('Skipped the update, no browser tab is connected.'), isNot(contains('WARNING'))),
              ),
              // Nothing else was logged about the update.
              contains('Rebuilding web assets'),
            ]),
          ),
        );
        expect(browser.calls, isNot(contains('ext.jaspr.reassemble')));
        expect(browser.calls, isNot(contains(_reloadHtmlCall)));
      });
    });
  }

  test('still warns about other errors of a hot reload', () async {
    await _withWorkflow(null, (fixture) async {
      final browser = await fixture.connectBrowser('browser');
      when(() => browser.service.reloadSources(any())).thenThrow(vm.RPCError('reloadSources', 100, 'Something else.'));

      await fixture.workflow.reloadClients();
      await expectLater(
        fixture.io.stdout.queue,
        emitsWithTimeout(emitsThrough(allOf(contains('Hot reload failed for client browser'), contains('WARNING')))),
      );
    });
  });

  /// Lets DWDS announce to the client of [browser] that it registered [service].
  Future<void> registerService(_Browser browser, String service) async {
    browser.loggingSocket.add(
      jsonEncode({
        'jsonrpc': '2.0',
        'method': 'streamNotify',
        'params': {
          'streamId': 'Service',
          'event': {
            'type': 'Event',
            'kind': 'ServiceRegistered',
            'timestamp': 0,
            'service': service,
            'method': 's0.$service',
            'alias': 'DWDS',
          },
        },
      }),
    );
    await pumpEventQueue();
  }

  test('refresh reloads the page through DWDS when it debugs Chrome', () async {
    await _withWorkflow(null, (fixture) async {
      final browser = await fixture.connectBrowser('browser');
      // Only registered when DWDS debugs Chrome.
      await registerService(browser, 'fullReload');
      await registerService(browser, 'ext.dwds.reload');

      await fixture.workflow.refreshClients();
      expect(browser.calls, ['s0.fullReload']);
    });
  });

  test('refresh lets the app reload its page when DWDS cannot', () async {
    await _withWorkflow(null, (fixture) async {
      final browser = await fixture.connectBrowser('browser');
      // Without Chrome debugging, DWDS registers this service as well,
      // but only answers it with "Reload not implemented".
      await registerService(browser, 'ext.dwds.reload');

      await fixture.workflow.refreshClients();
      expect(browser.calls, [_refreshCall]);
    });
  });
}

/// Connects a browser that still owes a restart: it missed the restart while
/// it didn't respond, and the catch-up failed.
Future<_Browser> _connectBrowserOwingRestart(_WorkflowFixture fixture) async {
  fixture.workflow.clients.callTimeout = const Duration(milliseconds: 100);
  final browser = await fixture.connectBrowser('hanging');
  final respond = Completer<void>();
  browser.beforeRpc = (method) async {
    if (method == 'reloadSources') await respond.future;
  };
  await fixture.workflow.reloadClients().timeout(const Duration(seconds: 5));
  await fixture.workflow.restartClients(incremental: true).timeout(const Duration(seconds: 5));

  browser.failingRpc = 'hotRestart';
  browser.calls.clear();
  respond.complete();
  await pumpEventQueue();
  expect(browser.calls, _restartCalls);
  await expectLater(
    fixture.io.stdout.queue,
    emitsWithTimeout(emitsThrough(contains('Catching up failed for client hanging'))),
  );

  browser.beforeRpc = null;
  browser.calls.clear();
  return browser;
}

/// Runs [test] against a `jaspr serve` workflow started with the
/// optional `--auto` mode [auto] in the rendering [mode], stopping it afterwards.
Future<void> _withWorkflow(
  String? auto,
  Future<void> Function(_WorkflowFixture) test, {
  JasprMode mode = JasprMode.client,
}) async {
  final io = FakeIO();
  addTearDown(io.tearDown);
  await io.runZoned(() async {
    final fixture = _WorkflowFixture(io);
    try {
      await fixture.start(auto, mode);
      await test(fixture);
    } finally {
      await fixture.stop();
    }
  });
}

/// A running `jaspr serve` command backed by fake IO, a fake build daemon,
/// and mocked DWDS browser connections.
class _WorkflowFixture {
  _WorkflowFixture(this.io);

  final FakeIO io;
  final dwds = _Dwds();
  final apps = StreamController<AppConnection>();
  final browsers = <_Browser>[];
  late final FakeBuildDaemon buildDaemon;
  late final ServeCommand command;
  late final Future<void> serve;
  Object? serveError;
  bool serveFinished = false;

  DevWorkflow get workflow => command.workflow;

  /// Starts `jaspr serve` and waits until it's serving and listening for apps.
  ///
  /// Modes other than client skip starting the server process.
  Future<void> start(String? auto, JasprMode mode) async {
    io.stdin.hasTerminalOverride = true;
    io.setupFakeProject('myapp', mode: mode.name);
    io.stubDartSDK();
    buildDaemon = io.setupFakeBuildDaemon();
    final runner = JasprCommandRunner(false, false);
    command = runner.commands['serve']! as ServeCommand;
    serve = runner
        .run(['serve', '--verbose', if (auto != null) '--auto=$auto', if (mode != JasprMode.client) '--skip-server'])
        .then<void>(
          (_) => serveFinished = true,
          onError: (Object error, StackTrace stack) {
            serveError = error;
            serveFinished = true;
          },
        );

    await expectLater(io.stdout.queue, emitsWithTimeout(emitsThrough('[BUILDER] Starting initial build...')));
    await io.runInitialBuild(buildDaemon);
    await expectLater(io.serverSockets.next, completion(isA<FakeServerSocket>()));
    await expectLater(
      io.stdout.queue,
      emitsWithTimeout(
        emitsThrough(mode == JasprMode.client ? '[LOG] Serving at http://localhost:8080' : contains('Skipping server')),
      ),
    );

    when(() => dwds.connectedApps).thenAnswer((_) => apps.stream);
    workflow.clients.listenTo(dwds);
  }

  /// Connects a new mocked browser with [appId] and
  /// waits until its client connection has started.
  Future<_Browser> connectBrowser(String appId) async {
    final browser = _Browser(appId);
    browsers.add(browser);
    when(() => dwds.debugConnection(browser.app)).thenAnswer((_) async => browser.debug);

    // The connection uses a separate VM service socket for logging and service
    // registration. Exercise its normal setup so onDone and disposal are real.
    final socket = FakeSocket(InternetAddress.loopbackIPv4, 0);
    when(() => io.sockets.connect('localhost', 9000)).thenAnswer((_) async => socket);
    final pendingLoggingSocket = io.upgradeToReverseWebSocket(socket);
    apps.add(browser.app);
    await pumpEventQueue();
    browser.loggingSocket = await pendingLoggingSocket;
    browser.loggingSocket.listen((data) {
      final request = jsonDecode(data as String) as Map<String, Object?>;
      browser.loggingSocket.add(
        jsonEncode({
          'jsonrpc': '2.0',
          'id': request['id'],
          'result': {'type': 'Success'},
        }),
      );
    });
    await browser.started.future;
    expect(workflow.clients.getConnection(appId)?.vmService, same(browser.service));
    expect(workflow.clients.getConnection(appId)?.devToolsUri, _Browser.devToolsUri);
    return browser;
  }

  /// Triggers an update with the keyboard [shortcut],
  /// or a successful build if `null`,
  /// and waits until each browser
  /// without a [_Browser.failingRpc] has completed [lastRpc].
  ///
  /// If [warning] is provided, also waits for it to be logged.
  Future<void> update(String lastRpc, {String? shortcut, String? warning}) async {
    final updated = [
      for (final browser in browsers)
        if (browser.failingRpc == null) browser.completedRpcs.stream.firstWhere((method) => method == lastRpc),
    ].wait;
    if (shortcut != null) {
      io.stdin.addBytes(utf8.encode(shortcut));
    } else {
      buildDaemon.sendMessage(
        BuildResults((b) {
          b.results.add(
            DefaultBuildResult((b) {
              b.target = 'web';
              b.status = BuildStatus.succeeded;
            }),
          );
        }),
      );
    }

    // Stop promptly on the original regression instead of waiting for a reload
    // that can never finish after BaseCommand shuts down the workflow.
    await Future.any([updated, serve]).timeout(const Duration(seconds: 10));
    expect(serveError, isNull);
    expect(serveFinished, isFalse);
    await updated;
    if (warning != null) {
      await expectLater(io.stdout.queue, emitsWithTimeout(emitsThrough(contains(warning))));
    }
    if (shortcut != null) {
      await expectLater(
        io.stdout.queue,
        emitsWithTimeout(emitsThrough('[CLIENT] ${shortcut == 'r' ? 'Reload' : 'Restart'} complete.')),
      );
    }
    await pumpEventQueue();
  }

  /// Stops the serve command and closes all fake connections.
  Future<void> stop() async {
    await command.stop();
    await serve;
    await apps.close();
    for (final browser in browsers) {
      await browser.loggingSocket.close();
      await browser.completedRpcs.close();
    }
    await buildDaemon.close();
  }
}

/// A mocked browser app connection with a VM service that records RPCs.
class _Browser {
  _Browser(String appId) {
    when(() => app.request).thenReturn(ConnectRequest(appId: appId, instanceId: appId, entrypointPath: 'main.dart'));
    when(() => app.runMain()).thenAnswer((_) => started.complete());
    when(() => debug.vmService).thenReturn(service);
    when(() => debug.ddsUri).thenReturn(_vmServiceUri);
    when(() => debug.uri).thenReturn(_vmServiceUri);
    when(() => debug.port).thenReturn(0);
    when(() => debug.devToolsUri).thenReturn(devToolsUri);
    when(() => debug.onDone).thenAnswer((_) => done.future);
    when(() => debug.close()).thenAnswer((_) async {
      if (!done.isCompleted) done.complete();
    });
    when(() => service.getVM()).thenAnswer((_) async {
      await _rpc('getVM');
      return vm.VM(
        isolates: [vm.IsolateRef(id: 'isolates/1', name: 'main')],
      );
    });
    when(() => service.reloadSources('isolates/1')).thenAnswer((_) async {
      await _rpc('reloadSources');
      return vm.ReloadReport(success: true);
    });
    when(() => service.callServiceExtension(any(), args: any(named: 'args'))).thenAnswer((invocation) async {
      final method = invocation.positionalArguments.first as String;
      await _rpc(method);
      return vm.Success();
    });
  }

  static const _vmServiceUri = 'ws://localhost:9000/ws';

  // The encoded query value lets the tests detect a client that rebuilds the DDS link.
  static final devToolsUri = Uri.http('localhost:9000', '/devtools/', {'uri': _vmServiceUri}).toString();

  final app = _App();
  final debug = _Debug();
  final service = _Vm();
  final started = Completer<void>();
  final done = Completer<void>();
  final completedRpcs = StreamController<String>.broadcast();

  /// The VM service methods called on this browser, in order.
  final calls = <String>[];
  late final WebSocket loggingSocket;

  /// A VM service method that should throw as if the browser disconnected.
  String? failingRpc;

  /// Called before each recorded RPC, allowing tests to pause mid-update.
  Future<void> Function(String method)? beforeRpc;

  Future<void> _rpc(String method) async {
    calls.add(method);
    await beforeRpc?.call(method);
    if (method == failingRpc) throw StateError('VM service disconnected');
    completedRpcs.add(method);
  }

  /// Closes the debug connection and waits for the client to be cleaned up.
  Future<void> disconnect() async {
    await debug.close();
    await pumpEventQueue();
  }
}

class _Dwds extends Mock implements Dwds {}

class _App extends Mock implements AppConnection {}

class _Debug extends Mock implements DebugConnection {}

class _Vm extends Mock implements vm.VmService {}

class _Server extends Mock implements ServerRunner {}
