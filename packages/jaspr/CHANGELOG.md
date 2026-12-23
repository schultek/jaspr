## Unreleased 0.24.0-beta.4

- Added support for `cli_completion` 0.7.x in `jaspr_cli` while retaining support for 0.6.x. With 0.7.x, projects that depend on `jaspr_cli` resolve `equatable` 3.x.
- Added `css.container()` to style elements based on the size of their container using `@container` rules, and the `containerType` and `containerName` styles properties.
- Fixed server rendering adding whitespace to the value of a `<textarea>` when it has line breaks or is longer than 100 characters.
- Fixed `context.cookies` throwing when any cookie of the request is empty or has a value that `dart:io` rejects, such as the JSON in the `g_state` cookie of Sign in with Google.

## 0.24.0-beta.3

### New Features and Improvements

- Nested `@client` components now hydrate independently of their parent `@client` components as their deferred libraries load, instead of blocking parent hydration until all nested clients finish loading.
  - As a result, a nested `@client` component may not yet be mounted in the component tree when its parent `@client` component first builds (its server-rendered DOM remains in place until it finishes loading).
- Client-side `runApp()` now throws a `StateError` if a root component is already mounted. Call `detachRootComponent()` on the binding returned by `runApp()` before mounting another root.
- Exported `NotificationListener` from `package:jaspr/jaspr.dart`.
- Added support for `package:build` 5.x in `jaspr_builder` while retaining support for 4.x.

### Breaking Changes

- **Breaking:** Pages now include the script of the server entrypoint's peer `.client.dart` file even when they render no `@client` components. Remove any script tag you added for it manually, as the client code would otherwise run twice. Standalone fragments still only include the script when they render a `@client` component.
- **Breaking**: `ResponseLike`, the result of `renderComponent()`, changed from a record typedef to a class.
  - Read it through its getters, such as `result.body`, or destructure it with `final ResponseLike(:statusCode, :body, :headers) = result;` instead of a record pattern.
  - Create one with `ResponseLike(statusCode: 200, body: bytes, headers: {})` instead of a record literal.
  - Call `result.toShelf()` to convert it to a shelf `Response`.
- **Breaking**: `RequestLike`, the request a `ServerAppBinding` renders, is now a class exported from `package:jaspr/server.dart`.
  - Create one with `RequestLike(url: '/', basePath: '/', headers: {})`, or from a shelf `Request` with `RequestLike.fromShelf(request)`.
  - Its `headers` (`Map<String, String>`) and `headersAll` (`Map<String, List<String>>`) are unmodifiable and case-insensitive, matching `context.headers` and `context.headersAll`.
- **Breaking**: Changed the `ChildSlotRenderObject` constructors to take the view's `SlottedDomRenderObject` first, as a custom `ChildSlot` receives it in `createRenderObject`.

### Fixes

- Fixed hot reload when adding new `@client` components, including the first client on a page.
  - Existing components keep their state when a new component has the same filename in another directory.
  - **Breaking:** `ClientOptions.clients` is now a function that returns the client registrations. Regenerate `*.client.options.dart` files with `jaspr_builder` if they don't update automatically.
- Fixed hydration failing with "Null check operator used on a null value." when a `@client` component mounts a server component parameter in a new parent element and the parameter has a nested `@client` component at its root.

- Fixed `Component.apply` above a `SlottedChildView` conflicting with the components rendered in its slots:
  - A slot's child now keeps its own attributes, rather than the applied ones, when the slot is added after the first render or moves to another view with its key.
  - Applied event handlers no longer fire more than once on elements inside nested views.
  - A view that replaces another over the same nodes no longer loses values that both views apply.
- Fixed removing or replacing a fragment inside another fragment, including `Component.empty()`, failing with "Cannot remove fragment from a different parent." when asserts are enabled (such as in `jaspr serve`), which stopped the update and left the old content in place.
- Fixed a hue rotation crossing zero in `Color.withHue` producing the wrong color.
- Fixed `Animation(count: double.infinity)` rendering `infinity`, which is not a valid `animation-iteration-count`, so the browser dropped the whole `animation` declaration. It now renders `infinite`.

- Fixed `context.headers` joining multiple `Cookie` headers with `,`, which does not separate cookies. They are now joined with `; `.
- Fixed `renderComponent()` throwing "Could not resolve project directory containing pubspec.yaml" when the program runs outside its package, such as a kernel or AOT snapshot, even when it loads no template. A missing project directory is now treated like a missing `web` directory.
- Fixed release builds returning body-only HTML when a request included `X-Jaspr-Reload: true`.

- Fixed hot reload and hot restart in `jaspr serve` timing out for every browser tab once tabs or browsers were closed. DWDS kept counting a closed tab as a client and waited for its response.
- Fixed a browser that `jaspr serve` skipped because it didn't respond in time (e.g. a tab in the background) showing outdated content until the next change. It now catches up on the reload it missed as soon as it responds again.
- Fixed `jaspr serve --auto refresh` not reloading the page unless Chrome was launched with `--launch-in-chrome`. DWDS can only reload the page when it debugs Chrome, so the app now reloads its own page otherwise.
- Fixed `jaspr serve` crashing with a `StdinException` right after starting when stdin is a device without a terminal, such as `/dev/null` (e.g. when started with `nohup` or from a script).
- Fixed `jaspr serve` crashing after the prompt to add `jaspr_builder`, and `jaspr create` crashing when selecting an option on Windows.
- Fixed `jaspr build` leaving files of the build in its output, where a static host or the built server published them with the site. It now removes `.build.manifest`, `.dart_tool/`, the assets in `packages/` of dependencies that are only used during the build (`analyzer`, `build_runner`, `build_web_compilers`, `dwds`, `vm_service` and `$sdk`) and the intermediate `.json` files of `jaspr_builder`.
- Fixed projects created with `--backend shelf` ignoring the port `jaspr serve` runs on, so `--port`, or another port when 8080 is taken, left the server unreachable. The created server now listens on the `PORT` environment variable, like the default server.
- Fixed `jaspr create` from a prerelease CLI adding the latest stable `jaspr_router`, `jaspr_content` and `jaspr_flutter_embed`, which require the previous `jaspr` version, so `dart pub get` failed in new projects with routing, Flutter embedding or the docs template. The CLI now adds the versions released together with it.

## 0.24.0-beta.2

- **Breaking**: Changed `open` on `dialog()` and `details()` to `bool?`. When it is not set, the browser controls the attribute, which fixes a rebuild closing a dialog opened with `showModal()` or `show()` and a `details` element the user opened. Pass `open: false` to keep the element closed.

- **Breaking**: Usages of `Component.apply` are now tracked across server-client boundaries and encoded on affected client component markers and elements. 
  - Using `Component.apply` on the server to wrap a client component now properly affects child components on the client after hydration.
  - Using `Component.apply` on the client to wrap a server component now properly applies properties to affected dom elements.

### Fixes

- Fixed `Component.apply` not applying to server-rendered components inside `@client` components on the client, and fixed applied properties not being removed from slotted child elements when toggled off.
  - Applied properties and classes are now tracked and cleanly removed on toggle-off without clearing the child element's own properties.
  - Slotted child views reset applied parameters and event listeners on reload before re-hydration.
- Fixed a server built with `dart build cli` on Linux with Dart 3.14 or later not finding its `web` directory and failing with "Could not resolve project directory containing pubspec.yaml" when no `pubspec.yaml` is above it. Since Dart 3.14 such a bundle keeps the snapshot in `lib/libdartaot<name>.so`, which `Platform.script` points at.
- Fixed `jaspr serve` with Flutter embedding or plugins failing on Flutter 3.50, which moved the precompiled DDC SDK to `kernel/ddc/canary` and `kernel/ddc/stable`.
- Fixed `jaspr build` and `jaspr serve` stopping a build daemon that another Jaspr process in the same directory started, which left that process serving empty 503 responses.
- Fixed `jaspr serve` not noticing when its build daemon exits without a shutdown notification. It now stops with an error instead of answering every request with an empty 503.
- Fixed `jaspr build` writing an invalid `sitemap.xml` when a route contains a character that XML requires to be escaped, such as the `&` in `/terms&conditions`.

## 0.24.0-beta.1

### New Features and Improvements

- Added support for passing a `ComponentMount` function (`Component Function(String)`) to `@decoder` methods (positional or named) to decode custom models with `Component` fields in `@client` components.

- Added `ServerApp.reassemble()` for servers that render Jaspr and reload code themselves.
  It notifies `ServerApp.onReassemble` listeners, such as the caches in `jaspr_content`.

- With `--skip-server`, `jaspr serve` and `jaspr daemon` run the proxy on `--port` when it is passed, so the server can be started with `JASPR_PROXY_PORT` up front.

### Fixes

- Fixed HTML duplication after hot-reload in client mode.
- Fixed hot-reload losing changes when a new build starts before the previous reload has finished.
- Fixed `jaspr serve` blocking all following reloads when a connected browser stops responding (e.g. a phone with the screen turned off).

- Fixed styles hot-reload recompiling all dependencies on every change on Windows.
- Fixed key shortcuts in `jaspr serve` not working on Windows.

- Fixed a fragment staying in the DOM after it is removed or replaced when its first or last child renders nothing, such as `Component.empty()`.
- Fixed a `Component.apply` above a `SlottedChildView` not applying to the start and end elements of its `ChildSlot.between` slots.

- `kReleaseMode` is now also true in product builds of the Dart VM, such as `dart compile exe` or `dart build cli`, not only with `-Djaspr.flags.release=true`. A server that embeds Jaspr and is built without `jaspr build` no longer renders in debug mode. This matches what `kDebugMode` was already documented to do.

## 0.24.0-beta.0

### Core Features

- Added stateful hot-reload support. Trigger a hot-reload by pressing `r` in the terminal during `jaspr serve`, or enable reload-on-save with `--auto reload`.

  In addition to hot-reloading client-side code, server-rendered components are now also reloaded when their code changes, as well as server-rendered content that is reloaded when its sources (such as Markdown) change.

  When using `styles: standalone` mode, generated stylesheets are also reloaded after changes while keeping client-side state.

- Added **Server Components** to allow for more fine-grained control over server-side rendered component trees. 

  With no API changes, `@client` components are now allowed to receive child components as constructor parameters, which will be rendered exclusively on the server.

  Read more about [Server Components](https://docs.jaspr.site/going_further/server_components).

- Overhauled the CLI interface with improved logging, interactive shortcuts and better surfacing of errors.

  - Added key shortcuts for hot-reloading (r), hot-restarting (R), launching Chrome with debugging support (l), opening DevTools (d) and safe quitting (q). 

  - **Breaking**: Removed `jaspr install-skills` command in favor of using Dart's `skills` package with `dart run skills@ get`. Both `jaspr create` and `jaspr update` now prompt to install skills automatically.

  - **Breaking**: Ports for the server and other sub-processes are now selected automatically based on availability. The `--web-port` and `--proxy-port` options are removed. It is still possible to choose the main port using `--port`, which is now validated for availability.

- Replaced Jaspr's implementation of `Listenable`, `ValueListenable`, `ChangeNotifier` and `ValueNotifier` with
  types from the [`listen`](https://pub.dev/packages/listen) package.

- Added support for Dart primary constructors for components, including `@client` components.

- **Breaking**: Renamed `Component.wrapElement` to `Component.apply` and added an optional `ApplyTarget target` parameter to target specific elements instead of only direct children.

- Added `@decoder` and `@encoder` support for enums.

- `css()` now renders its definitions as [nested css](https://developer.mozilla.org/en-US/docs/Web/CSS/CSS_nesting) rather than flattening them into one selector per rule.

  - A child whose selector is just `&` writes into its parent's block, or straight into a `@media`, `@supports` or `@layer` block nested in the parent, and a rule with neither properties nor children renders nothing. The output is equivalent for a single parent selector; a parent that is a selector list differs, since a nested selector resolves through `:is()` and takes the specificity of its most specific argument. 

  - **Breaking**: A child selector that appends to the parent's name no longer works: `css('.button', [css('&-active')])` used to produce `.button-active`, and native nesting has no such concatenation, so write it as a rule of its own outside the parent, `css('.button-active')`.

### API Changes

- **Breaking**: `ClientAppBinding` is now a singleton and can be accessed via `ClientAppBinding.ensureInitialized()`.
- **Breaking**: Removed support for the `attachBetween` parameter of `ClientAppBinding.attachRootComponent`.

- **Breaking**: Added a `dispose()` method to the `RenderObject` interface, which is called once a render object is no longer used, such as when its element unmounts. Custom `RenderObject` implementations must implement it to release the resources they hold, such as event listeners, or leave its body empty if they hold none.

- **Breaking**: Server render adapters now receive direct, nestable `ChildGroup` nodes instead of `ChildListRange` nodes, and `MarkupRenderObject` is now itself a `ChildNode` in at most one child list, replacing `ChildNodeData`.
- **Breaking**: `ChildList` is now exported by `package:jaspr/server.dart`, but its constructor is private. Access a render object's child list through `MarkupRenderObject.children`.

- **Breaking**: The following classes can no longer be extended, but can still be implemented: `RenderObject`, `RenderElement`, `RenderText`, `RenderFragment`, `RawableRenderObject`, `RawableRenderText`.
- **Breaking**: The following classes no longer be implemented, but can still be extended: `RenderAdapter`, `ElementBoundaryAdapter`, `HeadScopeAdapter`.
  Their subclasses must be declared `base`, `final`, or `sealed`.
- **Breaking**: The following classes can no longer be extended or implemented: `MarkupRenderObject`, `MarkupRenderElement`, `MarkupRenderText`, `MarkupRenderFragment`, `RootMarkupRenderObject`, `ChildList`.
  To customize server rendering, instead use render adapters.
- **Breaking**: The following APIs are no longer supported for use outside Jaspr:

  - `AttachAdapter`, previously exported by `package:jaspr/server.dart`.
  - `TemplateDocumentAdapter`, previously exported by `package:jaspr/server.dart`.
  - `BaseChildNode` and `ChildNodeBoundary`, previously available through an implementation import.
  - `BaseDocument`, previously exported by `package:jaspr/server.dart`. Use `Document.new` instead.
  - `TemplateDocument`, previously exported by `package:jaspr/server.dart`. Use `Document.template` instead.
  - `HeadDocument`, previously exported by `package:jaspr/server.dart`. Use `Document.head` instead.
  - `AttachDocument`, previously exported by `package:jaspr/server.dart`. Use `Document.body` instead.
  - `RootDomRenderObject`, `MultiChildDomRenderObject`, `HydratableDomRenderObject`, `EventBinding`, and `DomEventCallback`, previously exported by `package:jaspr/client.dart`.
  - The `AttributeOperation` extension on `Element`, previously exported by `package:jaspr/client.dart`.
  - `DomRenderObject.previousSibling`, `DomRenderObject.nextSibling`, `DomRenderObject.retakeNode`, and `DomRenderObject.finalize`.
  - `SchedulerBinding.scheduleBuild` and `SchedulerBinding.completeInitialFrame`, including the `completeInitialFrame` override in `ClientAppBinding`.
  - `SchedulerBinding.scheduleFrame` is now reserved for binding implementations. Custom bindings can still override it, but application code should no longer call it directly.

### Other Changes and Bug Fixes

- Require Dart 3.13 or later.
- Updated `package:analyzer` requirement to `>=13.3.0 <15.0.0`.
- Added `@Target` meta annotation to `@client`, `@encoder`, `@decoder`, and `@Import` annotations to indicate where they are allowed to be used.
- Added `--enable-experiment` to `jaspr build` and `jaspr serve` for Dart language experiments. It is passed on to `build_runner`, the server and the stylesheet generation.
- Fixed DOM nodes sometimes staying in place after their component is removed, keeping the component's event listeners, which could make handlers fire more than once.
- Fixed style generation in `standalone` mode when importing web libraries like `package:web` or `dart:js_interop`.
- Fixed hydration of nullable `@client` parameters that use custom codecs when their value is `null`.
- Fixed the server output of a client component that renders `<head>` when the document has no `<body>`.
- Fixed the `hasOuterHtml` matcher from `jaspr_test` never matching when compiled to Wasm.

## 0.23.5

- Fixed a dependency resolution problem when creating a new project by setting `build_web_compilers` to `4.8.5`.
- Fixed `RawText` (`raw()`) putting its nodes in the xhtml namespace, which made svg markup render as nothing. It is now parsed against the element the nodes are inserted into, which also covers markup that is only valid inside a specific parent, such as a `<td>` in a `<tr>`.
- Fixed a request failing with a 500 when the client sends an invalid `If-Modified-Since` header. The header is now dropped if it fails to parse, instead of throwing an error. Affects both the development proxy and the framework's server handler.

## 0.23.4

- Server rendering now fails with a 500 HTTP response instead of hanging indefinitely when an error occurs during the initial build, outside of a component's `build` method.
- Worked around a Dart VM bug that caused server rendering to crash on `linux_x64` due to a `NoSuchMethodError` inside `TaskChain.then`.

## 0.23.3

- Added `detachRootComponent()` to `ComponentsBinding` to cleanly unmount the root component.
- Updated `testClient` in `jaspr_test` to automatically unmount the root component and clean up `document.body` between test cases.
- Fixed asynchronous errors escaping the development proxy when falling back to the app root.
- Fixed repeated copying of nested build assets.
- The sitemap `priority` tag is now omitted when a route has no priority set, instead of always defaulting to `0.5`.
- Fixed a misconfiguration of server hotreload that caused `jaspr serve` consuming excessive CPU.
- Require `build_daemon ^4.1.4` to fix build error due to version mismatch.

## 0.23.2

- Added `basePath` property to `AppBinding` to support hosting applications under a sub-path.
- Exposed `basePath` parameter in `testComponents` and `handlerPath` in `ServerTester.request` to support testing under custom base paths.
- Support `analyzer` `^12.1.0`.
- Added a `--port` option to `jaspr build` for configuring the server port used during static generation.

## 0.23.1

- Fixed expression compilation when debugging a client-side application with an AOT installed CLI.
- No longer generates empty css files in standalone mode when no `@css` declarations are used.
- Jaspr now uses OS-specific directories for its settings and cache, better respecting platform conventions. 
  - The old directory at '~/.jaspr/' is automatically migrated to the new locations on first run.
  - The new directory location is:
     - when `DART_DATA_HOME` environment variable is set: `$DART_DATA_HOME/jaspr`
     - on **Windows**: `%LOCALAPPDATA%\Dart\jaspr`
     - on **Mac OS**: `$HOME/Library/Application Support/Dart/jaspr`
     - on **Linux**: `$XDG_STATE_HOME/Dart/jaspr` if `$XDG_STATE_HOME` is defined, and `$HOME/.local/state/Dart/jaspr` otherwise.
- The cli completion files are no longer auto-installed when the `JASPR_NO_COMPLETION` environment variable is set.

## 0.23.0

- Added **Agent Skills** for Jaspr, which can be installed with `jaspr install-skills`. 

- Multiple improvements to the Jaspr CLI:
  - Jaspr can now be installed with `dart install jaspr_cli` instead of `dart pub global activate jaspr_cli`.
  - Added `jaspr convert-html` command to automatically convert raw HTML to Jaspr code.
  - **Breaking** Removed `jaspr tooling-daemon` command. The functionality is now provided by the `jaspr_lints` package.
  - Improved logging and overall stability.

- Added `jaspr: styles: standalone` option to `pubspec.yaml`. 
  - When enabled, all `@css` declarations are rendered to a standalone `.css` file instead of being inlined in the pre-rendered HTML.
  - `@css` is now also allowed in client mode projects, where standalone mode is enabled by default.

## 0.22.4

- Allow `analyzer` versions 10.x.

- Added new `jaspr.styles: standalone` option to `pubspec.yaml`. 
  - When enabled, all `@css` declarations are output to a standalone `.css` file instead of being inlined in the HTML.
  - This is enabled by default in client mode, which is why `@css` is now allowed in client mode projects.

## 0.22.3

- Added `ServerApp.addMiddleware()` method to add custom middleware to Jaspr's HTTP server.

## 0.22.2

- Added `--web-port` and `--proxy-port` options to `jaspr serve` for configuring webdev and proxy server ports.
  - Allows running multiple Jaspr projects simultaneously with different ports.

- Fixed `testComponents` failing with `RawText` components due to `MarkupRenderObject` cast error.
  - Added `RawableRenderObject` and `RawableRenderText` interfaces for raw HTML text rendering support.
  - `MarkupRenderObject` and `TestRenderObject` now implement `RawableRenderObject`.
  - `MarkupRenderText` and `TestRenderText` now implement `RawableRenderText`.

- Fixed encoding of `lastmod` property in generated sitemap to be a valid W3C date string.
- Fixed launching debug builds in Safari.

- Added `--target-os` and `--target-arch` options to the build command to cross-compile server binaries.
- Added `--dart-define-from-file` option to the serve and build commands.
- Respect `PUB_HOSTED_URL` environment variable for custom pub mirrors.

- Added an example to show on pub.dev.

## 0.22.1

- Fixed bug when using `flutter: plugins` or `flutter: embedded` on Windows.
- Fixed generation of `*.client.options.dart` file in client mode.
- Improved detection of Flutter plugins by reading the generated `.flutter-plugins-dependencies` file.
- Fixed bug preventing event handlers from being updated in rebuilds.

## 0.22.0

- **Breaking** Changed project entrypoint conventions:

  - Any server entrypoint file must now end in `.server.dart` (e.g. `lib/main.server.dart`).
  - The generated server-side options file is now generated alongside the server entrypoint (e.g. as `lib/main.server.options.dart`) containing `defaultServerOptions`.
  - `Jaspr.initializeApp()` now requires the `package:jaspr/server.dart` import.

  - The project can contain at least one client entrypoint file ending in `.client.dart` (e.g. `lib/main.client.dart`) for client-side rendering (also available in **client** mode).
  - A new client-side Jaspr options file is generated alongside the client entrypoint (e.g. as `lib/main.client.options.dart`) containing `defaultClientOptions`.
  - Added a new `ClientApp` component that should be used inside the client entrypoint like this:

    ```dart
    // This file is lib/main.client.dart

    import 'package:jaspr/client.dart';
    import 'main.client.options.dart';

    void main() {
      Jaspr.initializeApp(
        options: defaultClientOptions,
      );

      runApp(
        const ClientApp(),
      );
    }
    ```

- **Breaking** Renamed `package:jaspr/browser.dart` library to `package:jaspr/client.dart`, as well as:

  - Renamed `BrowserAppBinding` class to `ClientAppBinding`.
  - Renamed `package:jaspr_test/browser_test.dart` library to `package:jaspr_test/client_test.dart`.
  - Renamed `testBrowser()` class to `testClient()`.

- **Breaking** Moved all html components, style classes and dom utilities including `div()` et al., `Styles`, `css`, `Color` et al., `events()`, `RawText`, and `ViewTransitionMixin` to a separate `package:jaspr/dom.dart` library.

  This reduces the "pollution" of the global namespace when importing `package:jaspr/jaspr.dart` and allows for more fine-grained control of imported APIs.

- **Breaking** All html components are now implemented as classes instead of functions, and can thereby used with `const`.

  This is mostly a structural change, as all components keep their lowercase names to have the familiar html-like syntax and differentiate to other Components. All standard uses of these components should still work as before, with a few exceptions when used with inferred typing (such as `var child = div([]);`), which may now require an explicit type annotation (such as `Component child = div([]);`) when assigning other values (such as `child = span([]);`).

- Deprecated `text()`, `fragment()` and `raw()` functions in favor of `Component.text()`, `Component.fragment()` and `RawText`, respectively.

  ```dart
  // Before:
  text('Hello World');
  fragment([ ... ]);
  raw('<div>Raw HTML</div>');

  // After (with dot-shorthands):
  .text('Hello World');
  .fragment([ ... ]);
  RawText('<div>Raw HTML</div>');
  ```

- Added `dl`, `dt`, and `dd` html components to `package:jaspr/dom.dart`.

- **Breaking** Removed deprecated `package:jaspr/ui.dart` library.

- **Breaking** Removed support for `jaspr.dev-command` option in `pubspec.yaml`.

- Added support for `jaspr.port` option in `pubspec.yaml` to specify the default port used by `jaspr serve`.
  This can still be overridden using the `--port` flag. If neither is set, the default port stays `8080`.

- Added support for `jaspr.flutter` option in `pubspec.yaml` to specify either support for Flutter embedding with `'embedded'` or support for Flutter plugins with `'plugins'`.

  This replaces the dependency on `jaspr_web_compilers` package, which is now discontinued. Instead, make sure to depend on `build_web_compilers` with a minimum version constraint of `4.4.6` or higher.

- **Breaking**: Removed `jaspr analyze` command, as the latest version of `jaspr_lints` can now be used directly with `dart analyze`.

- **Breaking**: `ResponseLike.body` (returned from `renderComponent()`) is now a `Uint8List` instead of `String`.
- Allow binary responses in `AppContext.setStatusCode`.

- Global `@css` styles from other packages will no longer be included automatically. To include them, import the file where they are defined.

- **Breaking** Changed `events()` method to accept only one optional type parameter for both `onInput` and `onChange` events.

- Added `Animation`, `Quotes` CSS properties.
- Added `Curve.linearFn()` easing function.
- Added `Gap.row()` and `Gap.column()` constructors.
- Added `Flex.grow()`, `Flex.shrink()` and `Flex.basis()` constructors.
- Added `Border.all()` constructor and deprecate the unnamed `Border` constructor.
- **Breaking**: `Transition`'s `duration` and `delay` are now of type `Duration` instead of `double`.
- Added `ms` and `seconds` extensions to `int` for simple conversion to `Duration`.
- **Breaking**: Changed `FontStyle.obliqueAngle` to accept `Angle` instead of `double`.
- Added `initial`, `inherit`, `revert`, `revertLayer` and `unset` to `Transition`, `TextShadow` and `BoxShadow`.
- Allow nesting non-empty `Filter.list` inside each other.

## 0.21.7

- `@Import` now supports defining extensions and properly checks elements inside the `show` parameter.
- Fixed bug when using `SyncStateMixin` or `@sync` on a `@client` component.
- Fixed bug with `checked` and `indeterminate` attributes not rendering correctly on `input` elements.
- Fixed allowing children for `path` tag by removing it from the list of self-closing tags.
- Deprecate the `package:jaspr/ui.dart` library that provides legacy utility components.
  For accessing Jaspr APIs, import `package:jaspr/jaspr.dart` instead.
  For the utility components, build your own or use a component library.

## 0.21.6

- Added `checked` and `indeterminate` parameters to `input()`. These will control the state of a checkbox or radio input.
- Fixed client hydration and debugging bug on chrome when running the app under a base path.

## 0.21.5

- Fixed regression in rendering implementation.

## 0.21.4

- Added `JasprBadge` component that renders a "Built with Jaspr" badge.
- Add the `--no-managed-build-options` flag to commands launching a build daemon. Without managed
  build options, users are responsible for configuring `build_web_compilers`.
- Fixed another whitespace rendering bug.

## 0.21.3

- Fix tooling daemon crash while analyzing component scopes.

## 0.21.2

- Added html domain to tooling daemon.

## 0.21.1

- Fix rendering issue with fragments.

## 0.21.0

**Read the full [Release Notes](https://docs.jaspr.site/releases/v/0.21.0) for this version.**

- **Breaking** Changed all `build()` methods and `builder` functions to return a single `Component` instead of `Iterable<Component>`. Use `jaspr migrate` to migrate automatically after updating.

- **Breaking** Introduced new `Component.element()`, `Component.text()`, `Component.fragment()` and `Component.wrapElement()` constructors, replacing `DomComponent()`, `Text()`, `Fragment()` and `DomComponent.wrap()`, respectively. Also added `Component.empty()` to create an empty fragment.

- Allow setting `Document(base: )` to `null`, and fix the path to the generated client script when no `<base>` element exists.

- Added `justifyItems`, `justifySelf` and `alignContent` styles properties.
- Added `filter` and `backdropFilter` styles properties.
- Added `all`, `appearance` and `aspectRatio` styles properties.

- Added `--include-source-maps` option to `jaspr build` command.

- Added `jaspr tooling-daemon` command and component scope analysis.
- Fixed sitemap generation bug in top-level route ('/')

- Require `sdk: ^3.8.0`.
- Update `analyzer` to `^8.0.0` and `build` to `^4.0.0`.

## 0.20.0

- **Breaking**: Removed the children parameter from `input` and `col` methods as
  they are void elements and shouldn't be passed children.
- **Breaking**: Replaced the children parameter from `script` method with a `String? content` parameter, as it can only contain text content. Also made `src` parameter optional.

- **Breaking**: Removed deprecated `Color.hex` and `Color.named` constructors.
- **Breaking**: Removed deprecated style groups (`Styles.box()`, `Styles.text()`, `Styles.background()`, etc. as well as `.box()`, `.text()`, etc.).
- **Breaking**: Removed deprecated `EdgeInsets` type.
- **Breaking**: Removed deprecated `Border.all` constructor.

- Added `withOpacity()`, `withLightness()`, `withHue()` and `withValues()` methods to `Color`.
- Added `figure` and `figcaption` html methods.
- Added the `wbr` html method for creating a line-break opportunity element.

- Moved `DomValidator` class to foundation library.
- Added support for disabling the sitemap generation for specific pages of `jaspr_content` sites.
- Better error handling for async components.
- Fixed an error where building too many routes in succession caused ports to be exhausted on macOS.

## 0.19.1

- Added `Color.currentColor` constant.
- Added `rx` and `ry` properties for svg `rect()`.
- Added `prefersContrast: Contrast.<more|less|noPreference>` to `MediaQuery`.
- Added `MediaQuery.raw()` for creating a custom media query from a `String`.

- Fixed rendering bug when nesting components with empty children.

## 0.19.0

- **BREAKING** `JasprOptions.useIsolates` is now `false` by default (was `true`).

  If you want to keep the old behaviour of rendering each request in a separate isolate, use `Jaspr.initializeApp(..., useIsolates: true)`.

- Added `allowedPathSuffixes` option to `Jaspr.initializeApp()` to enable handling route paths with extensions other than `html`.

- Added support for generating a **sitemap.xml** in static mode. To enable this, pass `--sitemap-domain=my.domain.com` to `jaspr build`.

  Add sitemap params like `changefreq` and `priority` to your routes by using `Route(settings: RouteSettings(priority: 0.5))` or set them through `ServerApp.requestRouteGeneration()`.

  Exclude routes from the sitemap through the `--sitemap-exclude` option to `jaspr build`.

  Read more about [Generating a Sitemap](https://docs.jaspr.site/dev/static_sites#generating-a-sitemap).

- Added support `@client` components from other packages.

  Components annotated with `@client` from other dependent packages are now also part of the js bundle when used during pre-rendering.

- **BREAKING** The `Flex(basis: ...)` style now accepts a `Unit` value directly instead of a `FlexBasis`.

- Allow nesting `css.media` and `css.supports` rules.
- Deprecated `Color.hex()` and `Color.named()` in favor of the default `Color()` constructor.

- Added `onReassemble` stream to `ServerApp`.

- Various bug fixes.

## 0.18.2

- Added `jaspr daemon` command to run a daemon server (used by the new [VSCode extension]()).
- Added `--launch-in-chrome` option to `jaspr serve` command to open the browser automatically.
- Added support for running `jaspr create .` in an empty directory.

## 0.18.1

- Better report errors during static build.
- Fixed flutter embedding issue with version 3.29.0.
- Added `onClick` override to the `a` html tag. When used, this will override the default behaviour of the link and not visit its url when clicked.
- Added `--extra-js-compiler-option` and `--extra-wasm-compiler-option` to `jaspr build` command.
- Added `// dart format off` and `// ignore_for_file: type=lint` headers to all generated files.

## 0.18.0

- **BREAKING** Changed `AppBinding`s `Uri get currentUri` to `String get currentUrl`.

- **BREAKING** Changed return type of `renderComponent()` from `Future<String>` to `Future<({int statusCode, String body, Map<String, List<String>> headers})>`.

  The rendered html is accessible through the `body` property. `statusCode` and `headers` can be used to create a response object when part of a custom http handler.

- Added `context.url` extension getter on both client and server.
- Added `context.headers`, `context.headersAll` and `context.cookies` extension getters on the server. These can be used to access the headers and cookies of the currently handled request.
- Added `context.setHeader()` and `context.setCookie()` and `context.setStatusCode()` extension on the server. These can be used to set headers, cookies and the status code of the response.

- Deprecated having seperate style groups (`Styles.box()`, `Styles.text()`, `Styles.background()`, etc. as well as `.box()`, `.text()`, etc.). All styling properties are now available under the single `Styles()` constructur and `.styles()` method.

  **Before:**

  ```dart
  css('.main')
    .box(width: 100.px, height: 100.px)
    .text(align: TextAlign.center)
    .background(color: Colors.blue);
  ```

  **After:**

  ```dart
  css('.main').styles(
    width: 100.px,
    height: 100.px,
    textAlign: TextAlign.center,
    backgroundColor: Colors.blue,
  );
  ```

- Deprecated `EdgeInsets` in favor of `Padding` and `Margin` types.
- **BREAKING** Moved `zIndex` property out of `Position` and directly into `Styles`.

- Added `userSelect`, `pointerEvents` and `content` properties to `Styles`.
- Added `Unit.maxContent`, `Unit.minContent`, `Unit.fitContent` and `Unit.expression()`.

## 0.17.1

- Update logo and website links.

## 0.17.0

- **BREAKING** Removed `currentState` from `GlobalKey`, use `GlobalStateKey` instead.
- Added `GlobalStateKey<T extends State>` to access the state of a component using `currentState`.

  ```dart
  // Use any State type as the type parameter.
  final GlobalStateKey<MyComponentState> myComponentKey = GlobalStateKey();

  /* ... */

  // Access the state from the key.
  MyComponentState? state = myComponentKey.currentState;
  ```

- Added `GlobalNodeKey<T extends Node>` to access native dom nodes using `currentNode`.

  ```dart
  import 'package:universal_web/web.dart';

  // Use any Node type (from package:universal_web) as the type parameter.
  final GlobalNodeKey<HTMLFormElement> myFormKey = GlobalNodeKey();

  /* ... */

  // Access the dom node from the key.
  HTMLFormElement? node = myFormKey.currentNode;
  ```

- Migrated all web imports from `package:web` to `package:universal_web`.
- Added `prefersColorScheme` parameter to `MediaQuery`.

## 0.16.4

- Added `--dart-define`, `--dart-define-client` and `--dart-define-server` to `serve` and `build` commands.
- Fixed attribute validation to support attribute names including `@` and `:`.

## 0.16.3

- Added `table` and related html methods.
- Added `value` parameter to `select()` method.
- Add 'standalone' option to `renderComponent` method.

## 0.16.2

- Fixed bug with empty `text('')` components.
- Fixed bug in `raw()` component.

## 0.16.1

- Fixed flutter embedding in new project scaffold.
- Fixed flutter embedding on mobile to always use canvaskit renderer.
- Fixed build command on windows to correctly end child process.

## 0.16.0

- **BREAKING** Migrated all packages to `package:web`, replacing `dart:html`.
- **BREAKING** Made `ComponentsBinding.attachRootComponent()` and `ComponentTester.pumpComponent()` synchronous.

- Added `InheritedModel<T>` similar to Flutters [InheritedModel](https://api.flutter.dev/flutter/widgets/InheritedModel-class.html)
- Added `css.layer()`, `css.supports()` and `css.keyframes()` rules.
- Added `ViewTransitionMixin` to use [view transitions](https://developer.mozilla.org/en-US/docs/Web/API/View_Transitions_API) in a `StatefulComponent`.

- Improved html formatting on the server to not introduce unwanted whitespaces.

- Fixed server issue during tests where the web directory would never resolve.
- Fixed issue with unhandled parameter types of client components.

## 0.15.1

- Include and setup `jaspr_lints` in newly created projects.
- Added `jaspr analyze` command to check all custom lints.
- Added css variable support with `Unit.variable()`, `Color.variable()`, `Angle.variable()` and `FontFamily.variable()`.

## 0.15.0

- Added support for using `@css` and `@encoder`/`@decoder` across other packages.

  1. Styles annotated with `@css` from other dependent packages are now also included in the pre-rendered css.
  2. Models (or extension types) that define `@encoder` and `@decoder` annotations from other dependent packages can
     now also be used together with `@client` components and `@sync` fields.

- **BREAKING** Component (or any class member) styles annotated with `@css` are now only included in the pre-rendered css if
  the file they are defined in is actually imported somewhere in the project.

  Top-level styles continue to be always included.

- Fixed issue with wrongly generated imports of `@encoder`/`@decoder` methods.
- Fixed spelling mistake from `spaceRvenly` to `spaceEvenly`
- Added default `BorderStyle.solid` to `BorderSide` constructor.

## 0.14.0

- **BREAKING** Calling `Jaspr.initializeApp()` is now required in static and server mode.

- **BREAKING** Removed `Head` component in favor of new `Document.head()` component.
  `Document.head()` has the same parameters as the old `Head` component and renders its children inside
  the `<head>` element.
- Added `Document.html()` and `Document.body()` to modify the attributes of `<html>` and `<body>`.

- **BREAKING** Removed `syncId` and `syncCodec` parameters from `SyncStateMixin`.
  `SyncStateMixin` now embeds its data locally in the pre-rendered html using standard json encoding.
- Added `@sync` annotation. Can be used on any field of a `StatefulComponent` to automatically sync its value.

  ```dart
  class MyComponentState extends State<MyComponent> with MyComponentStateSyncMixin {
    @sync
    String myValue;
  }
  ```

- **BREAKING** Removed `MediaRuleQuery` in favor of `MediaQuery`.
- Added `css.import()`, `css.fontFace()` and `css.media()` shorthands.
- Added `@css` annotation. Can be used on a list of style rules to automatically include them in the global styles.

  ```dart
  @css
  final styles = [
    css('.main').box(width: 100.px),
  ];
  ```

- Added `Fragment` component.
- Fixed missing html unescape in hydrated data.

## 0.13.3

- Added support for custom models as parameters to `@client` components.

  To enable this a custom model class must have two methods:

  - An instance method that encodes the model to a primitive value and is annotated with `@encoder`:

    ```dart
    @encoder
    String toJson() { ... }
    ```

  - A static method that decodes the model from a primitive value and is annotated with `@decoder`:

    ```dart
    @decoder
    static MyModel fromJson(String json) { ... }
    ```

  The method names can be freely chosen.
  The encoding type must be any primitive type (`String`, `int`, `List`, `Map`, etc.).

- Added `ListenableBuilder` and `ValueListenableBuilder` components.

- Added `Styles.list` for styling `ul` and `ol` elements.
- Added `TextDecoration.none` shorthand.

## 0.13.2

- Improved the performance of the building and diffing algorithm, and other performance improvements.
- Added `StatelessComponent.shouldRebuild` and `State.shouldRebuild` for possible skipping rebuilds as a performance improvement.

## 0.13.1

- Fixed namespace handling for nested svg elements.
- Fixed global key conflicts during server-side rendering by disabling them on the server.
- Change `testComponents(isClient: _)` default to true.

## 0.13.0

- Added `Head` component to render metadata inside the documents `<head>`.

  You can specify a title, metadata or custom children:

  ```dart
  Head(
    title: 'My Title',
    meta: {
      'description': 'My Page Description',
      'custom': 'my-custom-metadata',
    },
    children: [
      link(rel: "canonical" href: "https://mysite.com/example"),
    ],
  )
  ```

  Deeper or latter `Head` components will override duplicate elements:

  ```dart
  Parent(children: [
    Head(
      title: "My Title",
      meta: {"description": "My Page Description"}
    ),
    Child(children: [
      Head(
        title: "Nested Title"
      ),
    ]),
  ]),
  ```

  will render:

  ```html
  <head>
    <title>Nested Title</title>
    <meta name="description" content="My Page Description" />
  </head>
  ```

- Added `AsyncStatelessComponent` and `AsyncBuilder`.
  These are special components that are only available on the server (using `package:jaspr/server.dart`) and have an
  asynchronous build function.

- Improved internal framework implementation of different element types.

  - Added `BuildableElement` and `ProxyElement` as replacement for `MultiChildElement` and `SingleChildElement`.
  - Added `Element.didMount()` and `Element.didUpdate()` lifecycle methods.

- Fixed race condition where routes were skipped during static rendering.
- Fixed infinite loading bug for async server builds.
- Fixed hydration bug with empty or nested client components.
- Added documentation comments.

## 0.12.0

- **BREAKING** Removed `Document.file()`, instead use new `Document.template()`.

- Added `Document.template()` for loading template html files.

  Files that should be used with `Document.template()` must have the `.template.html` extension to differentiate
  between normal `.html` files that are served as-is. The `name` parameter provided to `Document.template()` must be the
  simple name of the file without extension, e.g. `Document.template(name: 'index')` loads the `web/index.template.html` file.

- Added the `lang` attribute to `Document()` constructor.
- Added `<main>` as `main_()` to the standard html components.

- Fixed bug with `PreloadStateMixin` and improved async server builds.
- Fixed crash with server hot-reload.
- Improved the shelf backend template for proper handling of server hot-reload.
- Fixed `DomValidator` to allow attributes with `.`.

## 0.11.1

- Fixed bug with base paths.

## 0.11.0

- **BREAKING** Changed jaspr configuration to require `jaspr.mode` in `pubspec.yaml`:

  The `jaspr.mode` option now sets the rendering mode and must be one of:

  - **static**: For building a statically pre-rendered site (SSG) with optional client-side hydration.
  - **server**: For building a server-rendered site (SSR) with optional client-side hydration.
  - **client**: For building a purely client-rendered site (SPA).

  This replaces the old `jaspr.uses-ssr` option.

- **BREAKING** Removed `jaspr generate` command in favor using the `jaspr build` command in combination with
  the new `jaspr.mode = static` option in `pubspec.yaml`.

- **BREAKING** Removed the `runServer()` method along with its support for adding middleware and listeners. Users should instead
  migrate to the custom backend setup using `package:shelf`.

- **BREAKING** Removed `rawHtml` flag from `Text` component and `text()` method, in favor of
  new `RawText` component and `raw()` method respectively, which fixes multiple bugs with the old implementation.

- Improved the `jaspr create` command by changing to a scaffolding system as replacement for templates.
  You will now be walked through a configuration wizard that creates a starting project based on the selected options.

- Removed `jaspr.uses-flutter` option. This is now auto-detected based on the dependencies.

- Styles can now be written more concise using the ability to chain style groups as well as the new `css()` method.

- Changes made to `main.dart` are now also hot-reloaded on the server.

- `Document` is no longer required when using server-side rendering. A basic document structure (`<html><head>...<body>...`)
  is automatically filled in.

- Improved how `@client` components are hydrated.

- The `jaspr build` command now accepts an optimization option. Minification (`-O 2`) enabled by default.

- Fixed `DomValidator` to allow special attributes with uppercase letters and colons.

- Exceptions thrown during `renderHtml` are now correctly passed through to the spawning isolate.

## 0.10.0

- **BREAKING** Restructured core libraries:

  - Removed `package:jaspr/html.dart` -> Use `package:jaspr/jaspr.dart` instead.
  - Renamed `package:jaspr/components.dart` to `package:jaspr/ui.dart`.

- **BREAKING** Updated `@client` components for a more streamlined usage.

  Annotated components no longer generate a `.g.dart` file and don't need to implement any generated mixin anymore.
  Instead, a single `lib/jaspr_options.dart` file is generated when using `@client` components.

  You must now call `Jaspr.initializeApp(options: defaultJasprOptions)` at the start of your app, where
  `defaultJasprOptions` is part of the newly generated `jaspr_options.dart` file.

  _Note:_ Calling `Jaspr.initializeApp()` will be required in a future version of Jaspr, and the cli will warn you
  when it's not called.

- **BREAKING** Changed type of the `classes` property of html components from `List<String>` to `String`. Multiple class
  names can be set using a single space-delimited string, e.g. `classes: 'class1 class2'`.
- **BREAKING** Event callbacks are now typed. The `events` property of html components now expects a
  `Map<String, void Function(Event)>` instead of the old `Map<String, void Function(dynamic)>`.

  In addition to this Jaspr comes with a new `events()` function to provide typed event handlers for common events, like
  `onClick`, `onInput` and `onChange`. Use it like this:

  ```dart
  anyelement(
    // Uses the [events] method to provide typed event handlers.
    events: events(
      onClick: () {
        print("Clicked");
      },
      // [value] can be typed depending on the element, e.g. `String` for text inputs or `bool` for checkboxes.
      onInput: (String value) {
        print("Value: $value");
      },
    ),
    [...]
  )
  ```

  Moreover, the html components `button`, `input`, `textarea` and `select` now also come with additional shorthand
  properties for their supported event handlers:

  ```dart
  button(
    onClick: () {
      print("Clicked");
    },
    [...]
  )
  ```

- **BREAKING** Refactored components inside the `package:jaspr/ui.dart` library. Some component properties have
  changed or been discontinued. Check the separate components for details.

- **BREAKING** Promoted `jaspr_web_compilers` to non-experimental status.

  This also changes the respective cli option from `jaspr create --experimental-web-compilers` (old) to
  `jaspr create --jaspr-web-compilers` (new).

- Added support for rendering `svg` elements.
  Also added `svg()`, `rect()`, `circle()`, `ellipse()`, `line()`, `path()` and `polygon()` components.

- Refactored rendering implementation to use `RenderObject`s.
- Added `NotificationListener` component.

- Added `Colors.transparent`.
- Added `Unit.auto`, `Unit.vw()` and `Unit.vh()` for responsive styling.
- Added `StyleRule.fontFace()` to add external font files.

- Several bug fixes and stability improvements when running `jaspr serve` or `jaspr build`.

## 0.9.3

- Fixed `melos format` on Windows.
- Fixed infinite loop attempting to find root directory on Windows when running a built Jaspr executable.
- Add `.exe` extension to the output of `jaspr build` on Windows.

## 0.9.2

- Fixed cli execution on windows.

## 0.9.1

- Improved the stability and logging of the cli and added the commands:
  - `clean` command to clean your project directory
  - `update` command to automatically update the cli to the latest version
  - `doctor` command to print information about the environment and project
- We added lightweight anonymous usage tracking to the cli. We use [mixpanel.com](https://mixpanel.com/home) and
  only process anonymized data. The usage statistics are made public and can be viewed here (TODO: Link will be added in next release).

  To opt out of usage tracking, use `jaspr --disable-analytics`.

## 0.9.0

- Added _Static Site Generation_ support.

  With the new `jaspr generate` command you can generate static pages from your Jaspr app. This requires a normal
  server-rendered Jaspr app and will output separate `.html` pages for each of your routes.

  To specify which routes your application should handle, either use `jaspr_router` or call
  `ServerApp.requestRouteGeneration('/my/route');` for each target route.

## 0.8.2

- Fixed client template to set `uses-ssr: false` correctly.

## 0.8.1

- Fixed bug with rebuilding the root component.

## 0.8.0

- Added `StyleRule.media({MediaRuleQuery query, List<StyleRule> styles})` to support `@media` css statements.

- Added support for Tailwind using the `jaspr_tailwind` integration.  
  Simply run `dart pub add jaspr_tailwind --dev` and start using tailwind classes in your Jaspr components.  
  For a full setup and usage guide see [Tailwind Integration Docs](https://docs.jaspr.site/eco/tailwind)

## 0.7.0

- Improved cli experience with better logging and progress indicators.
- Removed `--ssr` and `--flutter` cli options.
- Added support `jaspr` config section in `pubspec.yaml`.

  It is now possible to define certain configuration options for the Jaspr cli
  directly inside the `pubspec.yaml` file under the `jaspr` section.
  Initially supported options are:

  ```yaml
  jaspr:
    uses-ssr: true # or false; Toggles server-side-rendering on or off.
    uses-flutter: true # or false; Whether the project uses flutter element embedding.
  ```

## 0.6.2

- Added integrated support for seamless **flutter element embedding**.
  Refer to [Flutter Embedding Docs](https://docs.jaspr.site/going_further/flutter_embedding) on how to setup and use this.

## 0.6.1

- Fixed bug with `jaspr create`.

- Added prompts when running `jaspr create` without any arguments.
  This way the developer is guided through the creation process more dynamically.

## 0.6.0

- Added support for **flutter web plugins**.

  Jaspr apps can now depend-on and import flutter plugins that work on web. This is achieved by
  using a modified compiler toolchain: `jaspr_web_compilers`.

  To enable support for flutter plugins simply exchange your `build_web_compilers` dependency for `jaspr_web_compilers`:

  ```yaml
  dev_dependencies:
    jaspr_web_compilers: ^4.0.4
  ```

  For an example see [`examples/flutter_plugin_interop`](https://github.com/schultek/Jaspr/tree/main/examples/flutter_plugin_interop).

- Improved **flutter element embedding**.

  Flutter apps can now be directly embedded from your Jaspr codebase and integrated into
  the existing Jaspr component tree.

  This removes the need for any kind of interop between apps as they can directly communicate
  through the usual primitives of passing properties and callbacks.

  For an example see [`examples/flutter_embedding`](https://github.com/schultek/jaspr/tree/main/examples/flutter_embedding).

- `jaspr build` now outputs to `/build/jaspr` instead of `/build`.

## 0.5.0

- **BREAKING** Added `@client` as replacement for both `@app` and `@island`.

  Components annotated with `@client` act as entry points for the client application and are
  automatically detected, compiled and shipped to the client when using the `Document()` component.

  This combines the behaviour of the now removed `@app` and `@island` annotations, as well as the
  removed `Document.app()` and `Document.islands()` constructors. Use the default `Document()` constructor instead.

- **BREAKING** Removed `DeferRenderMixin` as async first builds are no longer permitted on clients.

- Added support for **Flutter element embedding**.

  Flutter apps can now easily be embedded within Jaspr sites. The cli supports the `--flutter` argument for both
  the `serve` and `build` commands to specify the entrypoint of the flutter application.

  The complete setup is demonstrated in the [flutter_embedding](https://github.com/schultek/jaspr/tree/main/examples/flutter_embedding)
  example.

- Fixed handling of initial uri.
- Added `SynchronousFuture`.

## 0.4.0

- **BREAKING** Bindings are no longer singletons.

  - `ComponentsBinding.instance`, `SchedulerBinding.instance` etc. were removed.
  - You can access the current binding through `BuildContext`s `context.binding` property.

- **BREAKING** Removed `ComponentTester.setUp()`, `BrowserTester.setUp()` and `ServerTester.setUp()`.

  - Use `testComponents()`, `testBrowser()` and `testServer()` instead.

- Requires Dart 3.0 or later.

## 0.3.0

- **BREAKING** The cli is now a separate package: `jaspr_cli`. To migrate run:

  ```shell
    dart pub global deactivate jaspr
    dart pub global activate jaspr_cli
  ```

  The usage stays the same with `jaspr create`, `jaspr serve` and `jaspr build`.

## 0.2.0

**BREAKING**: This is the first major release after the initial publish and contains several breaking changes.

- Update to Dart 2.17
- Rewrite of the rendering system that comes with a lot of improvements in stability and performance.
- Added support for custom backend & server setup.
- Added support for multiple apps on the client as well as island components.
- Added html utility components for common elements.
- Added `Styles` class for writing typed css in dart.
- Various other improvements throughout the framework.

## 0.1.5

- Refactor cli code [#12](https://github.com/schultek/jaspr/pull/12)
- Fixed issue with `jaspr serve`

## 0.1.4

- Added `--port` option to `jaspr serve` ([#6](https://github.com/schultek/jaspr/issues/6))
- Fixed `webdev` dependency constraint ([#5](https://github.com/schultek/jaspr/issues/5))

## 0.1.3

- Fixed domino dependency ([#4](https://github.com/schultek/jaspr/pull/4))
- Fixed build on windows ([#3](https://github.com/schultek/jaspr/issues/3))

## 0.1.2

- Added executable to `pubspec.yaml` ([#2](https://github.com/schultek/jaspr/issues/2))

## 0.1.1

- Fixed template for `jaspr create` ([#1](https://github.com/schultek/jaspr/pull/1))

## 0.1.0

- Initial version
