## Unreleased 0.6.0-beta.3

- Added support for `css.container()` in the `rules` of `ContentTypography`, which scopes its nested rules to the content like those of `css.media()`.
- Fixed `GitHubLoader` using GitHub's error response as the content of a page, such as when hitting the rate limit. Loading the page now fails instead, and with it `jaspr build`.
- Fixed all pages failing until the server restarted after a loader failed to load its routes, such as after a network error. The next request now loads them again.

## 0.6.0-beta.2

### New Features and Improvements

- Added `urlPrefix` parameter to `RouteLoaderBase` and the built-in route loaders,
  which mounts the pages of a loader under a URL prefix, such as `/docs/v2`.
  This lets one site serve several sets of pages side by side, such as multiple versions of the same docs.
  The paths of the pages don't include the prefix, so config patterns and relative asset paths stay the same.
- Added `PageConfig.matchUrlPrefix`, which resolves the config for the `urlPrefix` of the loader of each page, such as to configure each version of your docs differently.

### Fixes

- Fixed a page that failed to build, such as after a network error with `GitHubLoader`, failing with the same error on every request until its file changed or the server restarted.
  The next request now builds the page again.

## 0.6.0-beta.1

### New Features and Improvements

- Added `ignorePattern` parameter to `FilesystemLoader`, which skips the files whose path it matches from the start.
  This can be used to leave files such as `README.md` out of the pages.

- **Breaking**: Tightened the route loader classes, so that each customization has one supported way:

  - The following classes are now `final` and can no longer be extended or implemented: `FilesystemLoader` and `FilePageSource`, `GitHubLoader` and `GitHubPageSource`, `MemoryLoader`, `MemoryPageSource`, and `MemoryPage`.
    To load pages from another kind of source, extend `RouteLoaderBase` and `PageSource` instead.
  - `RouteLoader` is now an `interface` class and can no longer be extended, only implemented.
    To create a custom route loader, extend `RouteLoaderBase` instead, or implement `RouteLoader` directly.
  - `FilesystemLoader.addFile`, `removeFile`, `invalidateFile`, and `dependentSources` are now private. To choose which files become pages, use `filterExtensions` or `ignorePattern`.
  - `PageSource.loadPage` is now private. Call `PageSource.load()` instead.
  - `PageSource` now asserts that its path is relative, such as `blog/post.md`.
    Pages with an absolute path never got a route that could be reached.
  - These members are now marked as `@protected` and should no longer be used outside their subclasses.
    - `RouteLoaderBase`: `loadPageSources`, `addSource`, `removeSource`, `invalidateSource`, `invalidateRoutes`, `invalidateAll`, `getSourceForPage`, `onReassemble`, and `resolver`
    - `PageSource`: `buildPage` and `invalidate`
    To rebuild a page from outside its loader, call `Page.markNeedsRebuild()` instead.
  - These methods are now annotated with `@mustCallSuper`, so their overrides must call `super`:
    - `RouteLoaderBase`: `loadRoutes`, `addSource`, `removeSource`, `invalidateSource`, `invalidateRoutes`, and `invalidateAll`
    - `PageSource`: `invalidate`
  - `RouteLoaderBase.invalidateSource` no longer takes a `rebuild` parameter,
    and `removeSource` now discards the page of the removed source itself.

### Fixes

- Fixed pages not being rebuilt when a partial that is not a page source, such as a file excluded by `filterExtensions`, is edited while serving.
- Fixed pages not being rebuilt or removed while serving when the `FilesystemLoader` directory or the path of a partial is absolute or not normalized, such as with an absolute Liquid `includesPath` inside the loader directory.
- Fixed an uncaught error when a page that is loaded eagerly fails to rebuild while serving, such as after saving invalid front matter.
  The error now surfaces when the page is requested.
- Fixed `RSSOutput` writing feeds that are not valid RSS 2.0.
  Dates now use the RFC 822 format, text is escaped, and the `guid` is marked as not a permalink.

## 0.6.0-beta.0

- Require Dart 3.13 or later.

## 0.5.4

- Invalidate dependents of deleted partials while serving.

## 0.5.3

- Added `FileIcon` component.

## 0.5.2

- Fixed running templating multiple times for the same page when reloading or using secondary outputs.

## 0.5.1

- Fixed eager page loading exhausting file descriptors on macOS
  when building sites with a large number of file-sourced pages.

## 0.5.0

- New `AssetManager` class for handling content assets. Assets like images, videos, etc. can be co-located with the content and referenced by their relative path from a page.
  - Asset paths are resolved across Markdown files, page data and components using `context.resolveAsset('some/asset.png')`.
  - Only used assets are copied to the build output.
  - Assets can be hashed and otherwise transformed (e.g. resized) during build by using `AssetTransformer`s.

- Added `filterExtensions` parameter to `FilesystemLoader`, which allows filtering for specific file extensions. This can be used when co-locating assets and data files with the content to prevent them from being treated as pages.

- **Breaking** `FilesystemDataLoader` now ignores files it cannot parse (non json or yaml files), instead of returning a `String`.
- **Breaking**: `RouteLoaderBase` now accepts a generic type parameter for specifying the respective `PageSource` subclass.
- **Breaking**: `Page.path` is now always in posix format (using forward slashes), independent of the operating system.

## 0.4.5

- Ensure `context.page` and `context.pages` is only called on the server.
- `jaspr` upgraded to `0.22.0`

## 0.4.4

- Adjust styling of `DocsLayout` to be more responsive on large screens.

## 0.4.3

- Added a new `FileTree` component for rendering file tree structures.
- Enable adding a header based on the current page to `MarkdownOutput`.
- Fixed `TableOfContentsExtension` to correctly find headers in nested elements.
- Update `package:mustache_template` constraint to `^2.0.2`.
  This version adds support for emojis in templates,
  no longer requiring a dependency override.

## 0.4.2

- Fix `FilesystemLoader` not recognizing file changes on Linux.
- Fix the default `PageSource` stripping dots (`.`) from file names when loaded.

## 0.4.1

- `jaspr` upgraded to `0.21.1`
- `jaspr_router` upgraded to `0.7.3`

## 0.4.0

- The `LiquidTemplateEngine` is no longer `const`.
- Fixed resolution of partial files in `LiquidTemplateEngine`.
- Skip adding a `<style>` element for an empty `ContentTheme`.
- Fixed `HtmlParser` to treat html files as fragments.

## 0.3.0

- **Breaking**: `Page.data` now returns a `PageDataMap` with typed getters for
  the maps stored under `page` and `site`.
  It's also `final` now and should be modified using the `Page.apply` method.
- **Breaking**: The `data` parameters in `Page.new` and `MemoryPage.new` have been
  renamed to `initialData` to reflect they don't necessarily specify the final data.
- **Breaking**: `Header` has been moved to `package:jaspr_content/components/header.dart`.
- **Breaking**: `Sidebar` has been moved to `package:jaspr_content/components/sidebar.dart`.

- Added a new `Markdown` component for directly rendering markdown content from a `String`.
- Added support for `sitemap: false` in the page data to exclude pages from the sitemap.
- Ignores files and folders in the content directory starting with `.` (in addition to `_`).
- Require Dart 3.6 or later to match the other Jaspr packages.

- Renamed the `GithubButton` component to `GitHubButton`.
- Fixed `GitHubButton` not linking to the correct repository.
- Renamed the `GithubLoader` route loader to `GitHubLoader`.
- **Breaking:** Made `GitHubPageSource` private.
- Fixed subfolders in `Content` are not recognized on Windows.

## 0.2.0

- **Breaking**: Changed `MemoryPage.builder` to accept a `BuildContext` instead of a `Page` parameter.

- Adding or removing content files will now properly update the routes.
- Support `.yml` in addition to `.yaml` for data files.
- Fixed specifying the `layout` name in frontmatter.
- Fixed `ContentTheme.none` to not apply any styles.
- Fixed typo with `keepSuffixPattern` parameter in `FilesystemLoader` and `GithubLoader`.

## 0.1.1

- `jaspr` upgraded to `0.19.0`
- `jaspr_router` upgraded to `0.7.0`

## 0.1.0

- Initial version.
