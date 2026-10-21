import 'dart:async';
import 'dart:io';

import 'daemon.dart';
import 'domain.dart';

/// Semantic version of the JSON daemon protocol spoken by `jaspr daemon`.
///
/// Clients (such as IDE extensions) read this from the `daemon.connected`
/// event to negotiate supported capabilities:
/// - `0.4.2`: Initial Jaspr daemon protocol; `client.restart` requires `appId`.
/// - `0.5.0`: Emits `client.ready` once the `client` domain is registered and
///   supports workflow-level `client.reload` / `client.restart` (optional
///   `appId`, plus `skipServer` and `skipClientAppId` deduplication flags).
const String protocolVersion = '0.5.0';

/// A collection of method and events relevant to the daemon command.
class DaemonDomain extends Domain {
  DaemonDomain(Daemon daemon) : super(daemon, 'daemon') {
    registerHandler('version', _version);
    registerHandler('shutdown', _shutdown);

    sendEvent(
      'daemon.connected',
      {
        'version': protocolVersion,
        'pid': pid,
      },
    );
  }

  Future<String> _version(Map<String, dynamic> args) {
    return Future<String>.value(protocolVersion);
  }

  Future<void> _shutdown(Map<String, dynamic> args) {
    // Schedule shutdown after we return the result.
    Timer.run(daemon.shutdown);
    return Future<void>.value();
  }
}
