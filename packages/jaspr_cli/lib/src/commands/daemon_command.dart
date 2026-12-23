import '../daemon/logger.dart';
import '../dev/client_domain.dart';
import '../dev/dev_workflow.dart';
import '../helpers/daemon_helper.dart';
import 'dev_command.dart';

class DaemonCommand extends DevCommand with DaemonHelper {
  DaemonCommand() : super(logger: DaemonLogger()) {
    argParser.addFlag(
      'launch-in-chrome',
      help: 'Automatically launches your application in Chrome with the debug port open.',
      defaultsTo: true,
      negatable: true,
    );
  }

  @override
  String get description => 'Runs a daemon server.';

  @override
  String get name => 'daemon';

  @override
  bool get hidden => true;

  @override
  // ignore: overridden_fields
  final bool verbose = true;

  @override
  late final bool launchInChrome = argResults?.flag('launch-in-chrome') ?? true;

  @override
  Future<int> runCommand() async {
    return runWithDaemon((_) async {
      return super.runCommand();
    });
  }

  @override
  void handleDevWorkflow(DevWorkflow workflow) {
    daemon.registerDomain(
      ClientDomain(
        daemon,
        workflow,
        onReload: ({skipServer = false, skipClientAppIds}) =>
            triggerReload(skipServer: skipServer, skipClientAppIds: skipClientAppIds, failOnClientError: true),
        onRestart: ({skipServer = false, skipClientAppIds}) =>
            triggerRestart(skipServer: skipServer, skipClientAppIds: skipClientAppIds, failOnClientError: true),
      ),
    );
  }
}
