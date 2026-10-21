import * as vscode from "vscode";

import * as path from "path";
import { JasprServeDaemon } from "./jaspr/serve_daemon";
import { findJasprProjectFolders, fsPath } from "./helpers/project_helper";

export class JasprDebugConfigurationProvider
  implements vscode.DebugConfigurationProvider, vscode.Disposable
{
  constructor(private context: vscode.ExtensionContext) {}

  private _disposables: vscode.Disposable[] = [];

  dispose() {
    this._disposables.forEach((d) => d.dispose());
  }

  async resolveDebugConfiguration(
    folder: vscode.WorkspaceFolder | undefined,
    debugConfiguration: vscode.DebugConfiguration,
    token?: vscode.CancellationToken
  ): Promise<vscode.DebugConfiguration | undefined> {
    const process = new JasprServeDaemon();
    this._disposables.push(process);

    process.start(this.context, folder, debugConfiguration);

    return undefined;
  }
}

export class InitialLaunchJsonDebugConfigProvider
  implements vscode.DebugConfigurationProvider
{
  public async provideDebugConfigurations(
    folder: vscode.WorkspaceFolder | undefined,
    token?: vscode.CancellationToken
  ): Promise<vscode.DebugConfiguration[]> {
    const results: vscode.DebugConfiguration[] = [];

    const projectFolders = await findJasprProjectFolders();
    const rootFolder = folder ? fsPath(folder.uri) : undefined;

    if (projectFolders.length) {
      for (const projectFolder of projectFolders) {
        const name = path.basename(projectFolder);
        // Compute cwd, using undefined instead of empty if rootFolder === projectFolder
        const cwd = rootFolder
          ? path.relative(rootFolder, projectFolder) || undefined
          : undefined;

        results.push({
          name,
          cwd,
          request: "launch",
          type: "jaspr",
        });
        results.push({
          name: `${name} (release mode)`,
          cwd,
          request: "launch",
          type: "jaspr",
          args: ["--release"],
        });
      }
    } else {
      results.push({
        name: "Jaspr",
        request: "launch",
        type: "jaspr",
      });
    }

    return results;
  }
}

export class DynamicDebugConfigProvider
  implements vscode.DebugConfigurationProvider
{
  public async provideDebugConfigurations(
    folder: vscode.WorkspaceFolder | undefined,
    token?: vscode.CancellationToken
  ): Promise<vscode.DebugConfiguration[]> {
    const results: vscode.DebugConfiguration[] = [];

    const rootFolder = folder ? fsPath(folder.uri) : undefined;
    const projectFolders = await findJasprProjectFolders();
    for (const projectFolder of projectFolders) {
      const name = path.basename(projectFolder);
      // Compute cwd, using undefined instead of empty if rootFolder === projectFolder
      const cwd = rootFolder
        ? path.relative(rootFolder, projectFolder) || undefined
        : undefined;

      results.push({
        name: `${name} (Jaspr)`,
        cwd,
        request: "launch",
        type: "jaspr",
      });
      results.push({
        name: `${name} (Jaspr release mode)`,
        cwd,
        request: "launch",
        type: "jaspr",
        args: ["--release"],
      });
    }
    return results;
  }
}

/**
 * Observes DAP requests on attached `dart` debug sessions so VS Code's debug
 * toolbar buttons (Hot Reload / Restart) also trigger the full Jaspr workflow.
 *
 * Correlates `onWillReceiveMessage` requests with successful `onDidSendMessage`
 * responses so the workflow only runs after the adapter finishes reloading its
 * VM, and passes `skipServer` / `skipClientAppId` to avoid double-reloading
 * sources.
 */
export class JasprDebugAdapterTrackerFactory
  implements vscode.DebugAdapterTrackerFactory
{
  createDebugAdapterTracker(
    session: vscode.DebugSession
  ): vscode.ProviderResult<vscode.DebugAdapterTracker> {
    const processId = session.configuration._processId;
    if (!processId) {
      return undefined;
    }
    const daemon = JasprServeDaemon.getDaemonByProcessId(processId);
    if (!daemon) {
      return undefined;
    }

    const options = {
      skipServer: Boolean(session.configuration._isServer),
      skipClientAppId:
        typeof session.configuration._appId === "string"
          ? session.configuration._appId
          : undefined,
    };
    const pendingRequests = new Map<number, { isRestart: boolean }>();

    return {
      onWillReceiveMessage(message: any) {
        if (message?.type === "request" && typeof message.seq === "number") {
          if (message.command === "hotReload") {
            pendingRequests.set(message.seq, { isRestart: false });
          } else if (
            message.command === "restart" ||
            message.command === "hotRestart" ||
            ((message.command === "disconnect" ||
              message.command === "terminate") &&
              Boolean(message.arguments?.restart))
          ) {
            pendingRequests.set(message.seq, { isRestart: true });
          }
        }
      },
      onDidSendMessage(message: any) {
        if (
          message?.type === "response" &&
          typeof message.request_seq === "number"
        ) {
          const pending = pendingRequests.get(message.request_seq);
          if (pending) {
            pendingRequests.delete(message.request_seq);
            if (message.success !== false) {
              daemon.notifyExternalAction(pending.isRestart, options);
            }
          }
        }
      },
      onWillStopSession() {
        pendingRequests.clear();
      },
      onExit() {
        pendingRequests.clear();
      },
    };
  }
}
