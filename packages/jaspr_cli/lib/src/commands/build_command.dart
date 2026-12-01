import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http show Client, Response;
import 'package:io/ansi.dart';
import 'package:path/path.dart' as p;

import '../dev/client_runner.dart';
import '../dev/css_runner.dart';
import '../dev/flutter_runner.dart';
import '../dev/server_runner.dart';
import '../helpers/dart_define_helpers.dart';
import '../helpers/experiment_helpers.dart';
import '../helpers/port_helper.dart';
import '../helpers/print_logo.dart';
import '../helpers/proxy_helper.dart';
import '../logging.dart';
import '../process_runner.dart';
import '../project.dart';
import '../utils.dart';
import 'base_command.dart';

class BuildCommand extends BaseCommand with ProxyHelper {
  BuildCommand({super.logger}) {
    argParser.addOption(
      'input',
      abbr: 'i',
      help: 'Specify the entry file for the server app. Must end in ".server.dart".\nDefaults to the first found "*.server.dart" file in the project.',
    );
    argParser.addOption(
      'target',
      abbr: 't',
      help: 'Specify the compilation target for the executable (only in server mode)',
      allowed: ['exe', 'aot-snapshot', 'jit-snapshot'],
      allowedHelp: {
        'exe': 'Compile to a self-contained executable.',
        'aot-snapshot': 'Compile to an AOT snapshot.',
        'kernel': 'Compile to a portable kernel module.',
      },
      defaultsTo: 'exe',
    );
    argParser.addOption(
      'target-os',
      help: 'Compile to a specific target operating system (only in server mode)',
      allowed: ['linux', 'macos', 'windows'],
    );
    argParser.addOption(
      'target-arch',
      help: 'Compile to a specific target architecture (only in server mode)',
      allowed: ['arm', 'arm64', 'riscv64', 'x64'],
    );
    argParser.addOption(
      'port',
      abbr: 'p',
      help:
          'Specify a port to run the server on during static generation. '
          'Defaults to {jaspr.port} from pubspec.yaml or "$defaultServePort".',
    );
    argParser.addFlag('experimental-wasm', help: 'Compile to wasm', negatable: false);
    argParser.addMultiOption(
      'extra-js-compiler-option',
      help: 'Extra flags to pass to `dart compile js`.',
      defaultsTo: [],
      hide: true,
    );
    argParser.addMultiOption(
      'extra-wasm-compiler-option',
      help: 'Extra flags to pass to `dart compile wasm`.',
      defaultsTo: [],
      hide: true,
    );
    argParser.addOption(
      'optimize',
      abbr: 'O',
      help: 'Set the dart2js / dart2wasm compiler optimization level',
      allowed: ['0', '1', '2', '3', '4'],
      allowedHelp: {
        '0': 'No optimizations (only meant for debugging the compiler).',
        '1': 'Includes whole program analyses and inlining.',
        '2': 'Safe production-oriented optimizations (like minification).',
        '3': 'Potentially unsafe optimizations.',
        '4': 'More aggressive unsafe optimizations.',
      },
      defaultsTo: '2',
    );
    argParser.addFlag(
      'include-source-maps',
      help: 'Include source maps (and dart source files) in the output.',
      negatable: false,
      defaultsTo: false,
    );
    argParser.addOption(
      'sitemap-domain',
      help:
          'If set, generates a sitemap.xml file for the static site.\n'
          'The domain will be used as the base URL for the sitemap entries.',
    );
    argParser.addOption(
      'sitemap-exclude',
      help: 'A regex pattern of routes that should be excluded from the sitemap. ',
    );
    argParser.addFlag(
      'managed-build-options',
      help:
          'Whether jaspr will launch `build_runner` with options derived from command line arguments (the default).\n'
          'When disabled, builders compiling to the web need to be configured manually.',
      negatable: true,
      defaultsTo: true,
    );
    addDartDefineArgs();
    addExperimentArgs();
  }

  @override
  String get description => 'Build the full project.';

  @override
  String get name => 'build';

  @override
  String get category => 'Project';

  late final input = argResults!.option('input');
  late final useWasm = argResults!.flag('experimental-wasm');
  late final includeSourceMaps = argResults!.flag('include-source-maps');
  late final sitemapDomain = argResults!.option('sitemap-domain');
  late final sitemapExclude = argResults!.option('sitemap-exclude');
  late final managedBuildOptions = argResults!.flag('managed-build-options');

  @override
  Future<int> runCommand() async {
    await ensureInProject();
    printLogo();

    logger.write('Building ${cyan.wrap(project.name)} in ${cyan.wrap(project.requireMode.name)} rendering mode.');
    if (!verbose) {
      logger.write('Showing reduced log output. Pass --verbose to see all output.', level: Level.debug);
    }
    logger.write('\n');

    final dir = Directory('build/jaspr').absolute;
    final webDir = project.requireMode == JasprMode.server ? Directory('build/jaspr/web').absolute : dir;

    final entryPoint = await getServerEntryPoint(input);

    if (dir.existsSync()) {
      dir.deleteSync(recursive: true);
    }
    webDir.createSync(recursive: true);

    final indexHtml = File('web/index.html').absolute;
    final targetIndexHtml = File('${webDir.path}/index.html').absolute;

    var dummyIndex = false;
    var dummyTargetIndex = false;
    if (project.flutterMode == FlutterMode.embedded && !indexHtml.existsSync()) {
      dummyIndex = true;
      dummyTargetIndex = true;
      indexHtml
        ..createSync(recursive: true)
        ..writeAsStringSync(
          'This file (web/index.html) should not exist. If you see this message something went wrong during "jaspr build". Simply delete the file.',
        );
      guardResource(() {
        if (indexHtml.existsSync()) indexHtml.deleteSync();
      });
    }

    var hasBuildError = (await _buildWeb()) != 0;
    if (hasBuildError) {
      await stop();
      return 1;
    }

    final Future<int>? flutterResult;
    if (project.flutterMode == FlutterMode.embedded) {
      flutterResult = FlutterRunner.build(
        wasm: useWasm,
        logger: logger,
        copyToBuildDir: copyToBuildDir,
        guard: guardResource,
      );
    } else {
      flutterResult = null;
    }

    if (!hasBuildError) {
      final exitCode = await CssRunner.build(project: project, logger: logger, experiments: experiments);
      if (exitCode != 0) {
        hasBuildError = true;
      } else {
        await copyToBuildDir('.dart_tool/jaspr/generated');
      }
    }

    final serverDefines = getServerDartDefines();

    if (project.requireMode == JasprMode.server) {
      logger.write('Building server app...', tag: Tag.server, progress: ProgressState.running);

      final String? targetOS = argResults!.option('target-os');
      final String? targetArch = argResults!.option('target-arch');

      final compileTarget = argResults!.option('target')!;
      final extension = switch (compileTarget) {
        'exe' when Platform.isWindows && targetOS == null => '.exe',
        'aot-snapshot' => '.aot',
        'kernel' => '.dill',
        _ => '',
      };

      // if the compile target is NOT exe or aot-snapshot, but targetOS and/or targetArch isn't null
      // then throw an error letting the user know that cross-compilation isn't supported
      if (!['exe', 'aot-snapshot'].contains(compileTarget) && (targetOS != null || targetArch != null)) {
        logger.write(
          'Cross-compilation (--target-os or --target-arch) is only supported with --target=exe or --target=aot-snapshot. Current target: $compileTarget',
          tag: Tag.server,
          level: Level.error,
        );
        return 1;
      }

      final process = await ProcessRunner.instance.start(dartExecutable, [
        'compile',
        compileTarget,
        ...experimentArgs,
        if (targetOS != null) ...[
          '--target-os',
          targetOS,
        ],
        if (targetArch != null) ...[
          '--target-arch',
          targetArch,
        ],
        entryPoint!,
        '-o',
        './build/jaspr/app$extension',
        '-Djaspr.flags.release=true',
        for (final define in serverDefines.entries) '-D${define.key}=${define.value}',
      ], workingDirectory: Directory.current.path);

      await watchProcess('server build', process, progress: 'Compiling server executable.');
    } else if (project.requireMode == JasprMode.static) {
      logger.write('Preparing server for static rendering...', tag: Tag.server, progress: ProgressState.running);

      final Map<String, ({String? lastmod, String? changefreq, double? priority})?> generatedRoutes = {};
      final List<String> queuedRoutes = [];

      final serverStartedCompleter = Completer<void>();
      final explicitPort = argResults?.option('port');
      final int serverPort;
      if (explicitPort != null) {
        final parsed = int.tryParse(explicitPort);
        if (parsed == null || parsed < 1 || parsed > 65535) {
          logger.write(
            'Invalid port "$explicitPort". Must be a number between 1 and 65535.',
            tag: Tag.cli,
            level: Level.error,
          );
          return 1;
        }
        if (!await isPortAvailable(parsed)) {
          logger.write(
            'Port $explicitPort is already in use.\nPlease quit the running process or choose a different port.',
            tag: Tag.cli,
            level: Level.error,
          );
          return 1;
        }
        serverPort = parsed;
      } else {
        final defaultPort = int.tryParse(project.port ?? defaultServePort) ?? 8080;
        serverPort = await findAvailablePort(defaultPort);
      }

      final proxyPort = await findAvailablePort(int.parse(serverProxyPort), exclude: [serverPort]);

      await startProxy(
        proxyPort,
        onMessage: (message) {
          if (message case {'route': final String route}) {
            if (!serverStartedCompleter.isCompleted) {
              serverStartedCompleter.complete();
            }
            if (!generatedRoutes.containsKey(route)) {
              queuedRoutes.insert(0, route);
            }

            final lastmod = message['lastmod'] is String ? message['lastmod'] as String : null;
            final changefreq = message['changefreq'] is String ? message['changefreq'] as String : null;
            final priority = message['priority'] is num ? (message['priority'] as num).toDouble() : null;

            generatedRoutes[route] = (lastmod: lastmod, changefreq: changefreq, priority: priority);
          }
        },
      );

      final serverRunner = await ServerRunner.startForGeneration(
        entryPoint: entryPoint!,
        port: serverPort,
        proxyPort: proxyPort,
        serverDefines: serverDefines,
        experiments: experiments,
        logger: logger,
        serverStartedCompleter: serverStartedCompleter,
        guard: guardResource,
      );

      logger.write('\nGenerating pages:');

      final httpClient = http.Client();

      while (queuedRoutes.isNotEmpty) {
        final route = queuedRoutes.removeLast();

        logger.write(
          '${cyan.wrap('(${generatedRoutes.length - queuedRoutes.length}/${generatedRoutes.length})')} Generating "$route" ...',
        );

        http.Response response;
        try {
          response = await httpClient.get(Uri.parse('http://localhost:$serverPort$route'));
        } catch (e) {
          logger.write(
            'Failed to generate route "$route". ($e)',
            tag: Tag.cli,
            level: Level.error,
          );
          hasBuildError = true;
          continue;
        }

        if (response.statusCode != 200) {
          logger.write(
            'Failed to generate route "$route". (Received status code ${response.statusCode})',
            tag: Tag.cli,
            level: Level.error,
          );
          hasBuildError = true;
          continue;
        }

        final file = File(
          p.url.join(
            'build/jaspr',
            route.startsWith('/') ? route.substring(1) : route,
            p.url.extension(route).isEmpty ? 'index.html' : null,
          ),
        ).absolute;

        file.createSync(recursive: true);
        file.writeAsBytesSync(response.bodyBytes);

        if (response.headers['jaspr-sitemap-data'] case final String data) {
          if (data == 'false') {
            generatedRoutes[route] = null;
          } else {
            final sitemap = jsonDecode(data) as Object?;

            if (sitemap is! Map<String, Object?>) {
              logger.write(
                'Invalid sitemap data for route "$route". Expected a map, but got ${sitemap.runtimeType}.',
                tag: Tag.cli,
                level: Level.error,
              );
              hasBuildError = true;
              continue;
            }

            final originalRouteConfig = generatedRoutes[route];
            final lastModConfig = sitemap['lastmod'];
            final changeFrequencyConfig = sitemap['changefreq'];
            final priorityConfig = sitemap['priority'];

            generatedRoutes[route] = (
              lastmod: lastModConfig is String ? lastModConfig : originalRouteConfig?.lastmod,
              changefreq: changeFrequencyConfig is String ? changeFrequencyConfig : originalRouteConfig?.changefreq,
              priority: priorityConfig is num ? priorityConfig.toDouble() : originalRouteConfig?.priority,
            );
          }
        }
      }

      httpClient.close();
      await serverRunner.stop();

      logger.complete(!hasBuildError);

      if (sitemapDomain != null) {
        logger.write('Generating sitemap.xml...', tag: Tag.cli);

        final content = StringBuffer();
        content.writeln('<?xml version="1.0" encoding="UTF-8"?>');
        content.writeln('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">');

        var domain = sitemapDomain!;
        if (!domain.startsWith(RegExp('https?://'))) {
          domain = 'https://$domain';
        }

        final excludePattern = sitemapExclude != null ? RegExp(sitemapExclude!) : null;
        final now = DateTime.now().toW3CDateTimeString();

        // The sitemap protocol requires `&`, `'`, `"`, `>`, and `<` to be escaped,
        // such as in a route like `/terms&conditions`.
        const sitemapEscape = HtmlEscape(
          HtmlEscapeMode(
            escapeLtGt: true,
            escapeQuot: true,
            escapeApos: true,
          ),
        );

        for (final route in generatedRoutes.entries) {
          if (excludePattern != null && excludePattern.hasMatch(route.key)) {
            continue;
          }

          final sitemapData = route.value;
          if (sitemapData == null) {
            continue;
          }

          content.writeln('  <url>');
          content.writeln('    <loc>${sitemapEscape.convert('$domain${route.key}')}</loc>');
          content.writeln('    <lastmod>${sitemapData.lastmod?.toW3CDateTimeFormat() ?? now}</lastmod>');
          if (sitemapData.changefreq != null) {
            content.writeln('    <changefreq>${sitemapData.changefreq}</changefreq>');
          }
          if (sitemapData.priority != null) {
            content.writeln('    <priority>${sitemapData.priority}</priority>');
          }
          content.writeln('  </url>');
        }
        content.writeln('</urlset>');

        final sitemap = File(p.url.join('build/jaspr', 'sitemap.xml')).absolute;
        sitemap.createSync(recursive: true);
        sitemap.writeAsStringSync(content.toString());
      }

      dummyTargetIndex &= !(generatedRoutes.containsKey('/') || generatedRoutes.containsKey('/index'));
    }

    if (flutterResult != null) {
      hasBuildError |= (await flutterResult) != 0;
    }

    if (dummyIndex) {
      if (indexHtml.existsSync()) indexHtml.deleteSync();
      if (dummyTargetIndex && targetIndexHtml.existsSync()) {
        targetIndexHtml.deleteSync();
      }
    }

    if (hasBuildError) {
      logger.write(
        'Failed to build ${cyan.wrap(project.name)}. Check the logs above for more information.',
        level: Level.error,
      );
      return 1;
    }

    logger.write('');
    logger.write(
      wrapBox('Completed building ${cyan.wrap(project.name)} to ${cyan.wrap('build/jaspr/')}', borderColor: green),
    );
    return 0;
  }

  Future<int> _buildWeb() async {
    if (useWasm) {
      project.checkWasmSupport();
    }

    logger.write('Building web assets...', tag: Tag.builder, progress: ProgressState.running);

    final compiler = useWasm ? 'dart2wasm' : 'dart2js';

    final dartDefines = getClientDartDefines();
    if (project.flutterMode == FlutterMode.embedded) {
      dartDefines.addAll(FlutterRunner.getDartDefines(useWasm, true));
    }

    if (project.flutterMode != FlutterMode.none) {
      project.checkFlutterBuildSupport();
    }

    final args = [
      '-Djaspr.flags.release=true',
      '-O${argResults!.option('optimize')}',
      if (useWasm) //
        ...argResults!.multiOption('extra-wasm-compiler-option')
      else
        ...argResults!.multiOption('extra-js-compiler-option'),
      if (useWasm && project.flutterMode != FlutterMode.none)
        '--extra-compiler-option=--platform=${p.join(FlutterRunner.webSdkDir, 'kernel', 'dart2wasm_platform.dill')}',
      for (final entry in dartDefines.entries) //
        '-D${entry.key}=${entry.value}',
    ];

    List<String> additionalFlutterBuildArgs() {
      final librariesPath = p.join(FlutterRunner.webSdkDir, 'libraries.json');
      final sdkJsPath = FlutterRunner.precompiledDdcSdkDir(FlutterRunner.webSdkDir, ddcLibraryBundle: false);
      return [
        '--define=build_web_compilers:entrypoint=use-ui-libraries=true',
        '--define=build_web_compilers:entrypoint_marker=use-ui-libraries=true',
        '--define=build_web_compilers:ddc=use-ui-libraries=true',
        '--define=build_web_compilers:ddc_modules=use-ui-libraries=true',
        '--define=build_web_compilers:dart2js_modules=use-ui-libraries=true',
        '--define=build_web_compilers:dart2wasm_modules=use-ui-libraries=true',
        '--define=build_web_compilers:entrypoint=libraries-path=${jsonEncode(librariesPath)}',
        '--define=build_web_compilers:entrypoint=unsafe-allow-unsupported-modules=true',
        '--define=build_web_compilers:sdk_js=use-prebuilt-sdk-from-path=${jsonEncode(sdkJsPath)}',
      ];
    }

    final outputDir = 'build/jaspr${project.requireMode == JasprMode.server ? '/web' : ''}';
    final exitCode = await ClientRunner.build(
      buildOptions: [
        '--release',
        '--verbose',
        if (managedBuildOptions) ...[
          '--define=build_web_compilers:entrypoint=compiler=$compiler',
          '--define=build_web_compilers:entrypoint=${compiler}_args=${jsonEncode(args)}',
          if (project.flutterMode != FlutterMode.none) ...additionalFlutterBuildArgs(),
          if (includeSourceMaps) ...[
            '--define=build_web_compilers:dart2js_archive_extractor=filter_outputs=false',
            '--define=build_web_compilers:dart_source_cleanup=enabled=false',
          ],
        ],
        ...experimentArgs,
      ],
      outputDir: outputDir,
      logger: logger,
      guard: guardResource,
    );

    if (exitCode == 0) {
      logger.write('Completed building web assets.', tag: Tag.builder, progress: ProgressState.completed);

      _removeBuildFiles(outputDir);

      if (includeSourceMaps) {
        _fixSourceMaps(outputDir);
      }
    }
    return exitCode;
  }

  /// Dependencies that only take part in the build.
  static const _buildOnlyPackages = [
    r'$sdk',
    'analyzer',
    'build_runner',
    'build_web_compilers',
    'dwds',
    'vm_service',
  ];

  /// The intermediate files that jaspr_builder generates next to the libraries in `lib/`.
  ///
  /// It reads every file in `lib/` with one of these names as its own, so the build
  /// fails if a package has another file named like this.
  static final _libraryModule = RegExp(r'\.(client\.module|styles|codec|imports)\.json$');

  /// The intermediate files that jaspr_builder generates once per package, directly in `lib/`.
  static const _packageBundles = ['clients.bundle.json', 'styles.bundle.json', 'codec.bundle.json'];

  /// The intermediate files that jaspr_builder also generates for libraries outside of `lib/`.
  static final _webModule = RegExp(r'\.(codec|imports)\.json$');

  /// Removes the files from [root] that belong to the build and not to the site.
  ///
  /// build_runner adds its own working files and the non-Dart files of every dependency to an
  /// output directory, and leaves excluding them to the deploy step (dart-lang/build#1618).
  void _removeBuildFiles(String root) {
    final output = Directory(root).absolute;

    // Only read by build_runner to update an existing output directory, and
    // `jaspr build` starts from an empty one.
    final manifest = File(p.join(output.path, '.build.manifest'));
    if (manifest.existsSync()) manifest.deleteSync();

    final dartTool = Directory(p.join(output.path, '.dart_tool'));
    if (dartTool.existsSync()) dartTool.deleteSync(recursive: true);

    for (final file in output.listSync(recursive: true).whereType<File>()) {
      if (_isBuildFile(p.relative(file.path, from: output.path))) file.deleteSync();
    }

    for (final directory in output.listSync().whereType<Directory>()) {
      _deleteIfEmpty(directory);
    }
  }

  /// Whether the file at [path] in the web output is there for the build and not for the site.
  bool _isBuildFile(String path) {
    final segments = p.split(path);

    // Other packages stay, since a site can load their files from `packages/<name>/`.
    if (segments case ['packages', final package, _, ...]) {
      // Without managed build options the project chooses the compiler. DDC loads its runtime
      // from build_web_compilers, and compiles each package to files in `packages/<name>/`.
      //
      // Dart sources are only in the output with `--include-source-maps`, and the
      // source maps can refer to them.
      final isBuildOnly = managedBuildOptions && _buildOnlyPackages.contains(package) && p.extension(path) != '.dart';
      final isBundle = segments.length == 3 && _packageBundles.contains(segments.last);
      return isBuildOnly || isBundle || _libraryModule.hasMatch(path);
    }

    // build_runner keeps this name for the module of the library, so with the library
    // in `web/` the file is not one of the project's own.
    final library = File(p.join('web', path.replaceFirst(_webModule, '.dart'))).absolute;
    return _webModule.hasMatch(path) && library.existsSync();
  }

  /// Deletes [directory] if it contains no files, and returns whether it did.
  bool _deleteIfEmpty(Directory directory) {
    var isEmpty = true;
    for (final entity in directory.listSync()) {
      if (entity is! Directory || !_deleteIfEmpty(entity)) isEmpty = false;
    }
    if (isEmpty) directory.deleteSync();
    return isEmpty;
  }

  void _fixSourceMaps(String root) {
    final files = Directory(root).listSync(recursive: true);

    for (final file in files) {
      if (file is File && RegExp(r'\.dart\.js.*\.(map|deps)$').hasMatch(file.path)) {
        file.writeAsStringSync(file.readAsStringSync().replaceAll('org-dartlang-app://', ''));
      }
    }
  }
}

extension on DateTime {
  String toW3CDateTimeString() {
    final year = this.year.toString().padLeft(4, '0');
    final month = this.month.toString().padLeft(2, '0');
    final day = this.day.toString().padLeft(2, '0');
    final hour = this.hour.toString().padLeft(2, '0');
    final minute = this.minute.toString().padLeft(2, '0');
    final second = this.second.toString().padLeft(2, '0');
    final timeZoneSign = timeZoneOffset.inMinutes >= 0 ? '+' : '-';
    final timeZoneHours = timeZoneOffset.inHours.abs().toString().padLeft(2, '0');
    final timeZoneMinutes = timeZoneOffset.inMinutes.abs().remainder(60).toString().padLeft(2, '0');
    final timeZone = isUtc ? 'Z' : '$timeZoneSign$timeZoneHours:$timeZoneMinutes';
    return '$year-$month-${day}T$hour:$minute:$second$timeZone';
  }
}

extension on String {
  String toW3CDateTimeFormat() {
    return DateTime.parse(this).toW3CDateTimeString();
  }
}
