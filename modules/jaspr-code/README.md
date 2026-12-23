[![Github](https://img.shields.io/github/stars/schultek/jaspr?style=flat&label=stars&labelColor=333940&color=8957e5&logo=github)](https://github.com/schultek/jaspr)
[![Discord Chat](https://img.shields.io/discord/993167615587520602?logo=discord&logoColor=fff&labelColor=333940)](https://discord.gg/XGXrGEk4c6)
[![Contribute](https://img.shields.io/github/contributors/schultek/jaspr?logo=github&labelColor=333940)](https://github.com/schultek/jaspr)

The official [VS Code](https://code.visualstudio.com/) extension for the Jaspr web framework.

## Installation

This extension also requires the [Dart VSCode Extension](https://marketplace.visualstudio.com/items?itemName=Dart-Code.dart-code) to be installed.

## Creating a new project

To create a new Jaspr project, open the command palette (`Ctrl+Shift+P`) and select **Jaspr: New Project**. You are ask to choose from several templates and set a project folder.

![New Project](https://github.com/schultek/jaspr/blob/main/modules/jaspr-code/media/screenshots/new_project.png?raw=true)

## Debugging a Jaspr application

To run and debug a Jaspr applications, launch it using F5 or the Debug menu. The extension will start the debug process and attach the Dart debugger to it. 

---

When developing a Jaspr project in `static` or `server` mode, this starts a parent **Jaspr** debug session with a **Server** Dart debug session attached by default. You can optionally attach the **Client** Dart debugger on demand via **Jaspr: Attach Client Debugger** (or automatically by enabling `jaspr.debugClient`). Note that client-side hot reload is disabled while the Client debugger is attached; use Hot Restart to update client code.

| Sidebar | Dropdown. |
|---|---|
| ![Sidebar](https://github.com/schultek/jaspr/blob/main/modules/jaspr-code/media/screenshots/sidebar.png?raw=true) | ![Dropdown](https://github.com/schultek/jaspr/blob/main/modules/jaspr-code/media/screenshots/dropdown.png?raw=true)

Both processes will be managed by the main Jaspr terminal.

![Terminal](https://github.com/schultek/jaspr/blob/main/modules/jaspr-code/media/screenshots/terminal.png?raw=true)

To hot reload or hot restart while debugging, use the debug toolbar, press `r` / `Shift+R` (in debug mode or in the Jaspr terminal), or run **Jaspr: Hot Reload** / **Jaspr: Hot Restart** from the command palette.

To stop the server, use the Stop button in the debug toolbar, run **Jaspr: Stop**, or focus the Jaspr terminal and press `q` or `Ctrl+C`. This will stop the Jaspr process and all attached debugging sessions.

## Jaspr Commands

Through the command palette, you can access the following Jaspr commands:

- **Jaspr: New Project**: Create a new Jaspr project.
- **Jaspr: Serve**: Start the Jaspr dev server.
- **Jaspr: Hot Reload**: Hot reload the running Jaspr app.
- **Jaspr: Hot Restart**: Hot restart the running Jaspr app.
- **Jaspr: Attach Client Debugger**: Attach the Dart debugger to the running client app.
- **Jaspr: Stop**: Stop the running Jaspr dev server and debug sessions.
- **Jaspr: Clean**: Clean the Jaspr project folder.
- **Jaspr: Doctor**: Run the Jaspr doctor command.

## Snippets

The extension comes with the following snippets:

- `jstless`: Create a new StatelessComponent
- `jstful`: Create a new StatefulComponent
- `jhtml`: Insert a html component
- `jtext`: Insert a text component
- `jstyls`: Create a new styles definition
- `jevt`: Insert an event handler
- `jclick`: Insert a click event handler