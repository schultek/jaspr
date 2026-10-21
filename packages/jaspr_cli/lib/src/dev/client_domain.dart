// Copyright (c) 2019, the Dart project authors.  Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:async';

import '../daemon/daemon.dart';
import '../daemon/domain.dart';
import 'dev_workflow.dart';
import 'util.dart';

/// A collection of method and events relevant to the running application.
class ClientDomain extends Domain {
  ClientDomain(
    Daemon daemon,
    this.workflow, {
    required this.onReload,
    required this.onRestart,
  }) : super(daemon, 'client') {
    registerHandler('reload', _reload);
    registerHandler('restart', _restart);
    registerHandler('callServiceExtension', _callServiceExtension);
    registerHandler('stop', _stop);

    _handleAppConnections();
    // Signal that the `client` domain is registered and ready for requests.
    sendEvent('client.ready');
  }

  final DevWorkflow workflow;
  final Future<void> Function({bool skipServer, Set<String>? skipClientAppIds}) onReload;
  final Future<void> Function({bool skipServer, Set<String>? skipClientAppIds}) onRestart;

  StreamSubscription<dynamic>? _clientEventSubscription;

  Future<void> _handleAppConnections() async {
    _clientEventSubscription = workflow.clientEvents.listen((event) {
      sendEvent(event['method'] as String, event['params']);
    });
  }

  Future<Map<String, Object?>?> _callServiceExtension(Map<String, Object?> args) async {
    final appId = getStringArg(args, 'appId', required: true);
    final appState = workflow.clients.getConnection(appId);
    if (appState == null) {
      throw ArgumentError.value(appId, 'appId', 'Not found');
    }
    final methodName = getStringArg(args, 'methodName', required: true)!;
    final params = args['params'] != null ? (args['params'] as Map<String, Object?>) : <String, Object?>{};
    final response = await appState.vmService?.callServiceExtension(methodName, args: params);
    return response?.json;
  }

  Future<Map<String, Object?>> _reload(Map<String, Object?> args) async {
    return _restart({...args, 'fullRestart': false});
  }

  Future<Map<String, Object?>> _restart(Map<String, Object?> args) async {
    final fullRestart = getBoolArg(args, 'fullRestart') ?? false;
    final appId = getStringArg(args, 'appId', required: false);
    final skipServer = getBoolArg(args, 'skipServer') ?? false;
    final skipClientAppId = getStringArg(args, 'skipClientAppId', required: false);
    final rawSkipIds = args['skipClientAppIds'];
    final skipClientAppIds = <String>{
      ?skipClientAppId,
      if (rawSkipIds is List) ...rawSkipIds.whereType<String>(),
    };

    final stopwatch = Stopwatch()..start();
    final actionName = fullRestart ? 'hot restart' : 'hot reload';
    final progressId = fullRestart ? 'hot.restart' : 'hot.reload';

    sendEvent('app.progress', {
      'appId': ?appId,
      'id': '0',
      'message': 'Performing $actionName...',
      'progressId': progressId,
    });

    try {
      final effectiveSkipIds = skipClientAppIds.isEmpty ? null : skipClientAppIds;
      if (fullRestart) {
        await onRestart(skipServer: skipServer, skipClientAppIds: effectiveSkipIds);
      } else {
        await onReload(skipServer: skipServer, skipClientAppIds: effectiveSkipIds);
      }

      sendEvent('app.progress', {
        'appId': ?appId,
        'id': '0',
        'finished': true,
        'progressId': progressId,
      });
      sendEvent('app.log', {
        'appId': ?appId,
        'log': '${fullRestart ? 'Restarted' : 'Reloaded'} application in ${stopwatch.elapsedMilliseconds}ms',
      });
      return {'code': 0};
    } catch (e) {
      sendEvent('app.progress', {
        'appId': ?appId,
        'id': '0',
        'finished': true,
        'progressId': progressId,
      });
      return {'code': 1, 'message': e.toString()};
    }
  }

  Future<bool> _stop(Map<String, Object?> args) async {
    final appId = getStringArg(args, 'appId', required: true);
    final appState = workflow.clients.getConnection(appId);
    if (appState == null) {
      throw ArgumentError.value(appId, 'appId', 'Not found');
    }
    await appState.stop();
    return true;
  }

  @override
  void dispose() {
    _clientEventSubscription?.cancel();
  }
}
