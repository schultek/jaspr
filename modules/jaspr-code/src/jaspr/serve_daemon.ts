import * as vscode from "vscode";

import * as path from "path";
import { checkJasprInstalled } from "../helpers/install_helper";
import { SpawnedProcess, startJaspr } from "../helpers/process_helper";

let chalk: any;
(async () => {
  chalk = new (await import("chalk")).Chalk({ level: 1 });
})();

export class JasprServeDaemon implements vscode.Disposable {
  private _disposables: vscode.Disposable[] = [];

  private statusBarItem: vscode.StatusBarItem | undefined;
  private displayStatus:
    | "starting"
    | "running"
    | "failed"
    | "stopped"
    | undefined;

  private emitter: vscode.EventEmitter<string> =
    new vscode.EventEmitter<string>();
  private terminal: vscode.Terminal | undefined;
  private parentSession: vscode.DebugSession | undefined;
  private sessions: vscode.DebugSession[] = [];
  private ignoredTerminations: WeakSet<vscode.DebugSession> = new WeakSet();
  private process: SpawnedProcess | undefined;

  private status: "running" | "stopped" | "disposed" = "running";
  private folder: vscode.WorkspaceFolder | undefined;
  private randomId: number = 0;
  private runName: string = "";

  private static _activeDaemons: Map<number, JasprServeDaemon> = new Map();
  public static activeDaemon: JasprServeDaemon | undefined;

  public static getDaemonByProcessId(
    processId: number
  ): JasprServeDaemon | undefined {
    return this._activeDaemons.get(processId);
  }

  public static getActiveDaemon(): JasprServeDaemon | undefined {
    // Prefer the daemon owning the currently selected debug session so
    // multi-project workspaces target the user's active session first.
    const activeSession = vscode.debug.activeDebugSession;
    if (activeSession) {
      for (const daemon of this._activeDaemons.values()) {
        if (
          daemon.status === "running" &&
          daemon.parentSession === activeSession
        ) {
          return daemon;
        }
      }
      if (activeSession.configuration?._processId) {
        const daemon = this.getDaemonByProcessId(
          activeSession.configuration._processId
        );
        if (daemon && daemon.status === "running") {
          return daemon;
        }
      }
      // If a non-Jaspr debug session is focused, avoid hijacking its hotkeys.
      return undefined;
    }
    if (this.activeDaemon && this.activeDaemon.status === "running") {
      return this.activeDaemon;
    }
    for (const daemon of this._activeDaemons.values()) {
      if (daemon.status === "running") {
        return daemon;
      }
    }
    return undefined;
  }

  private nextRequestId: number = 1;
  private lastReloadTime: number = 0;
  private lastRestartTime: number = 0;
  // Reported by `daemon.connected`; used to negotiate CLI capabilities
  // (e.g. workflow-level reload/restart without `appId` in >= 0.5.0).
  private protocolVersion: string | undefined;
  // The CLI registers its `client` domain only after the initial build finishes;
  // requests triggered earlier are queued until readiness is signaled.
  private clientDomainReady: boolean = false;
  private pendingAction:
    | {
        fullRestart: boolean;
        options?: { skipServer?: boolean; skipClientAppIds?: Set<string> };
      }
    | undefined;
  // Aggregates concurrent DAP responses (e.g. when `dart.hotReload` broadcasts
  // to both Server and Client sessions) before dispatching one workflow request.
  private externalActionBuffer:
    | {
        fullRestart: boolean;
        skipServer: boolean;
        skipClientAppIds: Set<string>;
        timer: NodeJS.Timeout;
      }
    | undefined;
  private suppressTrackerCount: number = 0;
  // Active client `appId`s from `client.debugPort` / `client.stop`, used for
  // older CLIs (< 0.5.0) that require `appId` and for DAP deduplication.
  private clientAppIds: Set<string> = new Set();
  // Maps `appId` -> `wsUri` from `client.debugPort` so the user can attach the
  // Client debugger on demand via `jaspr.attachClientDebugger`.
  private availableClientDebugPorts: Map<string, string> = new Map();
  // Maps in-flight JSON-RPC request IDs to method names to surface errors.
  private pendingRequests: Map<string, string> = new Map();
  // Tracks in-flight `startDebugging` calls so rapid triggers don't spawn duplicates.
  private pendingDebugUris: Set<string> = new Set();

  public setParentSession(session: vscode.DebugSession): void {
    this.parentSession = session;
  }

  async start(
    context: vscode.ExtensionContext,
    folder?: vscode.WorkspaceFolder,
    debugConfiguration?: vscode.DebugConfiguration
  ): Promise<void> {
    const isInstalled = await checkJasprInstalled();
    if (!isInstalled) {
      void this.dispose();
      return;
    }

    this.folder = folder;
    this.randomId = Math.floor(Math.random() * 1000000);
    this.runName = debugConfiguration?.name ?? "Jaspr";

    JasprServeDaemon.activeDaemon = this;
    JasprServeDaemon._activeDaemons.set(this.randomId, this);
    void vscode.commands.executeCommand("setContext", "jaspr:isRunning", true);

    this.statusBarItem = await vscode.window.createStatusBarItem(
      vscode.StatusBarAlignment.Left,
      2
    );

    this._disposables.push(
      vscode.commands.registerCommand(
        `jaspr.statusClicked.${this.randomId}`,
        () => {
          if (this.displayStatus === "stopped") {
            this.dispose();
          } else {
            this.terminal?.show();
          }
        }
      )
    );

    this.statusBarItem.name = "Jaspr Status";
    this.statusBarItem.text = "$(loading~spin) Starting Jaspr...";
    this.statusBarItem.command = `jaspr.statusClicked.${this.randomId}`;
    this.statusBarItem.tooltip = "Click to show the Jaspr terminal";

    this.statusBarItem.show();
    this.displayStatus = "starting";

    await this._startJaspr(context, debugConfiguration);
  }

  async _startJaspr(
    context: vscode.ExtensionContext,
    debugConfiguration?: vscode.DebugConfiguration
  ) {
    await this._startTerminal(context);

    await this._startProcess(debugConfiguration);

    this._disposables.push(
      vscode.debug.onDidStartDebugSession((session) => {
        if (session.configuration._processId !== this.randomId) {
          return;
        }
        this.sessions.push(session);
        if (this.displayStatus === "starting") {
          this.statusBarItem!.text = "$(zap) Jaspr is running";
          this.displayStatus = "running";
        }
      })
    );

    this._disposables.push(
      vscode.debug.onDidTerminateDebugSession((session) => {
        const index = this.sessions.indexOf(session);
        if (index !== -1) {
          this.sessions.splice(index, 1);
          if (
            this.status === "running" &&
            session.configuration._isServer &&
            !this.ignoredTerminations.has(session)
          ) {
            void this.dispose();
          }
        }
      })
    );
  }

  async _startTerminal(context: vscode.ExtensionContext) {
    const terminalReady = new Promise<vscode.Terminal>((resolve) => {
      const terminal = vscode.window.createTerminal({
        name: "Jaspr",
        iconPath: vscode.Uri.file(
          context.asAbsolutePath("media/icons/jaspr.svg")
        ),
        pty: {
          onDidWrite: this.emitter.event,
          handleInput: (data: string) => {
            if (this.status === "disposed") {
              return;
            }
            if (this.status === "stopped") {
              this.dispose();
              return;
            }

            if (data.length === 1 && data.charCodeAt(0) === 3) {
              // Ctrl+C
              this.stop();
              return;
            }

            if (data === "r") {
              this.reload();
            } else if (data === "R") {
              this.restart();
            } else if (data === "q") {
              this.stop();
            }
          },
          open: () => resolve(terminal),
          close: () => this.dispose(),
        },
      });
    });

    this.terminal = await terminalReady;
    this.terminal.show();
  }

  async _startProcess(debugConfiguration?: vscode.DebugConfiguration) {
    const args = [
      "daemon",
      ...(debugConfiguration?.args ?? []),
    ];

    let folder = this.folder?.uri.fsPath;
    if (debugConfiguration?.cwd) {
      folder = path.resolve(folder ?? "", debugConfiguration.cwd);
    }

    this.process = startJaspr(args, folder ?? "");
    if (!this.process) {
      this.emitter.fire("Failed to start Jaspr process.\r\n");
      void this.dispose();
      return;
    }
    this.process.stdout.setEncoding("utf8");
    this.process.stdout.on("data", (data: Buffer | string) => {
      this.handleData(data, false);
    });
    this.process.stderr.setEncoding("utf8");
    this.process.stderr.on("data", (data: Buffer | string) => {
      this.handleData(data, true);
    });
    this.process.on("close", (code: any) => {
      if (!code) {
        this.emitter.fire("Jaspr Serve exited successfully.\r\n");
        this.emitter.fire("Press any key to close the terminal.\r\n");
      } else {
        this.emitter.fire(`Jaspr Serve exited with code ${code}.\r\n`);
        this.emitter.fire("Press any key to close the terminal.\r\n");
        if (this.displayStatus === "starting" && this.status !== "stopped") {
          this.statusBarItem!.text = "$(warning) Jaspr failed to start";
          this.displayStatus = "failed";
          this.terminal?.show();
        }
      }
      if (this.displayStatus !== "stopped") {
        this.statusBarItem!.text = "$(check) Jaspr stopped (click to close)";
        this.statusBarItem!.tooltip = "Click to close Jaspr";
        this.displayStatus = "stopped";
      }
      this.stop();
    });
    this.process.on("exit", (code: any) => {
      console.log("exit", code);
    });
  }

  private getAttachedClientAppIds(): Set<string> {
    const ids = new Set<string>();
    for (const session of this.sessions) {
      if (typeof session.configuration._appId === "string") {
        ids.add(session.configuration._appId);
      }
    }
    return ids;
  }

  public reload(): void {
    const now = Date.now();
    if (now - this.lastReloadTime < 250) {
      return;
    }
    this.lastReloadTime = now;
    void this.triggerReloadOrRestart(false);
  }

  public attachClientDebugger(): void {
    if (this.availableClientDebugPorts.size === 0) {
      void vscode.window.showInformationMessage(
        "No running Jaspr client found yet."
      );
      return;
    }
    let attached = false;
    for (const [appId, wsUri] of this.availableClientDebugPorts) {
      if (this.attachDebugger("Client", wsUri, appId || undefined)) {
        attached = true;
      }
    }
    if (!attached) {
      void vscode.window.showInformationMessage(
        "Jaspr client debugger is already attached."
      );
    }
  }

  public restart(): void {
    const now = Date.now();
    if (now - this.lastRestartTime < 250) {
      return;
    }
    this.lastRestartTime = now;
    void this.triggerReloadOrRestart(true);
  }

  /**
   * Called by `JasprDebugAdapterTrackerFactory` after an attached Dart debug
   * session finishes a DAP reload/restart. Aggregates concurrent session
   * responses (e.g. `dart.hotReload` broadcasting to Server and Client) into a
   * single workflow request so no session's skip flag is dropped.
   */
  public notifyExternalAction(
    fullRestart: boolean,
    options: { skipServer?: boolean; skipClientAppId?: string }
  ): void {
    if (this.suppressTrackerCount > 0) {
      return;
    }
    if (this.externalActionBuffer) {
      clearTimeout(this.externalActionBuffer.timer);
    }
    const buffer = this.externalActionBuffer ?? {
      fullRestart: false,
      skipServer: false,
      skipClientAppIds: new Set<string>(),
      timer: undefined as unknown as NodeJS.Timeout,
    };
    buffer.fullRestart = buffer.fullRestart || fullRestart;
    buffer.skipServer = buffer.skipServer || Boolean(options.skipServer);
    if (options.skipClientAppId) {
      buffer.skipClientAppIds.add(options.skipClientAppId);
    }
    buffer.timer = setTimeout(() => {
      this.externalActionBuffer = undefined;
      void this.triggerReloadOrRestart(buffer.fullRestart, {
        skipServer: buffer.skipServer,
        skipClientAppIds: buffer.skipClientAppIds,
      });
    }, 50);
    this.externalActionBuffer = buffer;
  }

  /**
   * Protocol 0.5.0+ supports workflow-level `client.restart` without `appId`
   * (plus `skipServer` / `skipClientAppIds` flags). Earlier CLIs require `appId`.
   */
  private supportsWorkflowReload(): boolean {
    if (!this.protocolVersion) {
      return false;
    }
    const parts = this.protocolVersion.split(".").map((p) => parseInt(p, 10));
    const major = parts[0] || 0;
    const minor = parts[1] || 0;
    return major > 0 || minor >= 5;
  }

  private markClientDomainReady(): void {
    if (this.clientDomainReady) {
      return;
    }
    this.clientDomainReady = true;
    const action = this.pendingAction;
    if (this.externalActionBuffer) {
      clearTimeout(this.externalActionBuffer.timer);
      this.externalActionBuffer = undefined;
    }
    this.pendingAction = undefined;
    if (action) {
      void this.triggerReloadOrRestart(action.fullRestart, action.options);
    }
  }

  private async reloadAttachedSessions(options?: {
    skipServer?: boolean;
    skipClientAppIds?: Set<string>;
  }): Promise<void> {
    const sessionsToReload = this.sessions.filter((session) => {
      if (options?.skipServer && session.configuration._isServer) {
        return false;
      }
      const appId = session.configuration._appId;
      if (typeof appId === "string" && options?.skipClientAppIds?.has(appId)) {
        return false;
      }
      return true;
    });
    if (sessionsToReload.length === 0) {
      return;
    }
    this.suppressTrackerCount++;
    try {
      await Promise.allSettled(
        sessionsToReload.map((session) => session.customRequest("hotReload"))
      );
    } finally {
      this.suppressTrackerCount--;
    }
  }

  private async triggerReloadOrRestart(
    fullRestart: boolean,
    options?: { skipServer?: boolean; skipClientAppIds?: Set<string> }
  ): Promise<void> {
    if (this.status !== "running" || !this.process) {
      return;
    }
    if (!this.clientDomainReady) {
      const existing = this.pendingAction;
      const mergedIds = new Set<string>(existing?.options?.skipClientAppIds);
      options?.skipClientAppIds?.forEach((id) => mergedIds.add(id));
      this.pendingAction = {
        fullRestart: (existing?.fullRestart ?? false) || fullRestart,
        options: {
          skipServer:
            (existing?.options?.skipServer ?? false) ||
            Boolean(options?.skipServer),
          skipClientAppIds: mergedIds.size > 0 ? mergedIds : undefined,
        },
      };
      return;
    }
    if (this.supportsWorkflowReload()) {
      // Always skip client VM hot reload for any attached Client debugger so
      // DWDS does not pause Chrome (even when triggered from the Server session).
      const skipClientAppIds = new Set<string>(options?.skipClientAppIds);
      if (!fullRestart) {
        for (const id of this.getAttachedClientAppIds()) {
          skipClientAppIds.add(id);
        }
      }
      this.sendRequest("client.restart", {
        fullRestart,
        ...(options?.skipServer ? { skipServer: true } : {}),
        ...(skipClientAppIds.size > 0
          ? { skipClientAppIds: [...skipClientAppIds] }
          : {}),
      });
      return;
    }
    if (this.clientAppIds.size === 0) {
      void vscode.window.showWarningMessage(
        "Hot reload/restart requires a connected client or a newer version of jaspr_cli."
      );
      return;
    }
    // On protocol < 0.5.0, `client.restart` with `fullRestart: false` only
    // calls `reassemble()`. Reload VM sources via any non-skipped attached
    // Dart sessions first before sending the legacy reassemble requests.
    if (!fullRestart) {
      await this.reloadAttachedSessions(options);
    }
    for (const appId of this.clientAppIds) {
      this.sendRequest("client.restart", { appId, fullRestart });
    }
  }

  public sendRequest(method: string, params?: any): void {
    if (this.status !== "running" || !this.process) {
      return;
    }
    const id = `${++this.nextRequestId}`;
    this.pendingRequests.set(id, method);
    const request = [{ method, params, id }];
    this.process.stdin.write(JSON.stringify(request) + "\n");
  }

  async stop(): Promise<void> {
    if (this.status === "stopped" || this.status === "disposed") {
      return;
    }
    this.status = "stopped";
    if (JasprServeDaemon.activeDaemon === this) {
      JasprServeDaemon.activeDaemon = undefined;
    }
    JasprServeDaemon._activeDaemons.delete(this.randomId);
    if (JasprServeDaemon._activeDaemons.size === 0) {
      void vscode.commands.executeCommand("setContext", "jaspr:isRunning", false);
    }
    if (this.externalActionBuffer) {
      clearTimeout(this.externalActionBuffer.timer);
      this.externalActionBuffer = undefined;
    }
    this.pendingAction = undefined;
    this.clientDomainReady = false;
    this.clientAppIds.clear();
    this.availableClientDebugPorts.clear();
    this.pendingRequests.clear();
    this.pendingDebugUris.clear();
    if (this.process?.stdin.writable) {
      this.process.stdin.write('[{"method":"daemon.shutdown", "id": "0"}]\n');
    }
    const sess = this.sessions;
    this.sessions = [];
    const parent = this.parentSession;
    this.parentSession = undefined;
    for (const session of sess) {
      void vscode.debug.stopDebugging(session);
    }
    if (parent) {
      void vscode.debug.stopDebugging(parent);
    }
  }

  private isDisposing: boolean = false;

  async dispose() {
    if (this.status === "disposed" || this.isDisposing) {
      return;
    }
    this.isDisposing = true;
    const proc = this.process;
    await this.stop();
    this.process = undefined;
    if (proc && proc.exitCode === null && !proc.killed) {
      // Give `daemon.shutdown` a brief window to exit cleanly before SIGTERM.
      const killTimer = setTimeout(() => {
        if (proc.exitCode === null && !proc.killed) {
          proc.kill();
        }
      }, 1000);
      proc.once("exit", () => clearTimeout(killTimer));
    }

    this.statusBarItem?.dispose();
    this.statusBarItem = undefined;
    this.terminal?.dispose();
    this.terminal = undefined;
    this.emitter.dispose();
    this._disposables.forEach((d) => d.dispose());
    this._disposables = [];
    this.status = "disposed";
  }

  handleData(data: Buffer | string, isError: boolean) {
    let str = data.toString();
    let lines = str.trimEnd().split("\n");
    for (let line of lines) {
      line = line.trimEnd();

      if (line.startsWith("[{") && line.endsWith("}]")) {
        let event: any;
        try {
          const json = JSON.parse(line);
          event = json[0];
        } catch (_) {}
        if (event) {
          this.handleEvent(event);
          continue;
        }
      }

      this.handleEvent({
        event: "daemon.log",
        params: { message: chalk.gray(line) },
      });
    }
  }

  handleEvent(event: any) {
    if (event.id !== undefined) {
      const id = String(event.id);
      const method = this.pendingRequests.get(id);
      this.pendingRequests.delete(id);
      if (event.error) {
        const msg =
          typeof event.error === "string"
            ? event.error
            : JSON.stringify(event.error);
        this.emitter.fire(`Request ${method ?? id} failed: ${msg}\r\n`);
        void vscode.window.showErrorMessage(
          `Jaspr ${method ?? "request"} failed: ${msg}`
        );
      } else if (
        event.result &&
        typeof event.result.code === "number" &&
        event.result.code !== 0
      ) {
        const msg = event.result.message || `exit code ${event.result.code}`;
        this.emitter.fire(`Request ${method ?? id} failed: ${msg}\r\n`);
        void vscode.window.showErrorMessage(
          `Jaspr ${method ?? "request"} failed: ${msg}`
        );
      }
      return;
    }

    var eventName = event.event;
    var params = event.params;

    if (eventName === "daemon.connected") {
      this.protocolVersion = params?.version;
      return;
    }

    if (eventName === "daemon.log") {
      let log: string = params.message || "";
      log = log.replaceAll("\\033", "\x1b").split('\r\n').flatMap(line => line.split('\n')).join('\r\n');

      this.emitter.fire(log + "\r\n");
      return;
    }

    if (eventName === "client.ready") {
      this.markClientDomainReady();
      return;
    }

    if (eventName === "client.debugPort") {
      if (params?.appId) {
        this.clientAppIds.add(params.appId);
      }
      if (params?.wsUri) {
        this.availableClientDebugPorts.set(params.appId ?? "", params.wsUri);
      }
      this.markClientDomainReady();
      const debugClient = vscode.workspace
        .getConfiguration("jaspr")
        .get<boolean>("debugClient", false);
      if (debugClient) {
        this.attachDebugger("Client", params.wsUri, params?.appId);
      }
      return;
    }
    if (eventName === "client.stop") {
      if (params?.appId) {
        this.clientAppIds.delete(params.appId);
      }
      this.availableClientDebugPorts.delete(params?.appId ?? "");
      const session = this.sessions.find(
        (s) =>
          s.configuration._processId === this.randomId &&
          s.configuration._appId === params.appId
      );
      if (session !== undefined) {
        this.ignoredTerminations.add(session);
        void vscode.debug.stopDebugging(session);
      }
      return;
    }

    if (eventName === "server.started") {
      this.markClientDomainReady();
      this.attachDebugger("Server", params.vmServiceUri);
      return;
    }

    //this.emitter.fire(JSON.stringify(event) + "\r\n");
  }

  attachDebugger(name: string, vmServiceUri: string, appId?: string): boolean {
    if (
      this.pendingDebugUris.has(vmServiceUri) ||
      this.sessions.find((s) => s.configuration.vmServiceUri === vmServiceUri)
    ) {
      return false;
    }
    this.pendingDebugUris.add(vmServiceUri);

    const debugConfig: vscode.DebugConfiguration = {
      name: name + " | " + this.runName,
      request: "attach",
      type: "dart",
      vmServiceUri: vmServiceUri,
      _processId: this.randomId,
      _isServer: name === "Server",
      ...(appId ? { _appId: appId } : {}),
    };

    if (name === "Client") {
      const msg =
        "Client debugger attached: client-side hot reload is disabled while debugging the client. Use Hot Restart to update client code.";
      this.emitter.fire(`${chalk?.yellow ? chalk.yellow(msg) : msg}\r\n`);
      void vscode.window.showWarningMessage(msg);
    }

    void Promise.resolve(
      vscode.debug.startDebugging(
        this.folder,
        debugConfig,
        this.parentSession ? { parentSession: this.parentSession } : undefined
      )
    ).finally(() => {
      this.pendingDebugUris.delete(vmServiceUri);
    });
    return true;
  }
}
