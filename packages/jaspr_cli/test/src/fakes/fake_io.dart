import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;

import 'package:async/async.dart';
import 'package:cli_util/cli_util.dart' as cli_util;
import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:jaspr_cli/src/process_runner.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import 'fake_socket.dart';

class FakeIO {
  FakeIO({void Function(String context, FileSystemOp operation)? fileSystemOpHandler})
    : fs = MemoryFileSystem(opHandle: fileSystemOpHandler ?? (_, _) {}),
      process = MockProcessRunner(),
      sockets = MockSockets(),
      stdin = FakeStdin(),
      stdout = FakeIOSink(),
      stderr = FakeIOSink() {
    fs.directory('/root').createSync();
    fs.currentDirectory = io.Directory('/root');

    throwOnMissingStub(process);
  }

  late final MemoryFileSystem fs;
  final MockProcessRunner process;
  final MockSockets sockets;

  final Set<int> inUsePorts = {};

  final _serverSocketsController = StreamController<FakeServerSocket>();
  // Filter port 0, which is used internally by DWDS/DDS so to not interfere
  // with test server bindings.
  late final StreamQueue<FakeServerSocket> serverSockets = StreamQueue(
    _serverSocketsController.stream.where((s) => s.port != 0),
  );

  void notifyServerSocket(FakeServerSocket socket) {
    _serverSocketsController.add(socket);
  }

  final FakeStdin stdin;
  final FakeIOSink stdout;
  final FakeIOSink stderr;
  bool stdoutHasTerminal = false;

  int? _exitCode;
  int? get exitCode => _exitCode;

  T runZoned<T>(T Function() body) {
    return io.IOOverrides.runZoned(
      () => Zone.current
          .fork(
            zoneValues: {
              cli_util.environmentOverridesKey: {'DART_SDK': '/fake'},
            },
          )
          .run(() => ProcessRunner.runZoned(body, process)),
      getCurrentDirectory: () => fs.currentDirectory,
      setCurrentDirectory: (path) => fs.currentDirectory = path,
      createFile: fs.file,
      createDirectory: fs.directory,
      createLink: fs.link,
      fseGetType: (p, followLinks) => fs.type(p, followLinks: followLinks),
      fseGetTypeSync: (p, followLinks) => fs.typeSync(p, followLinks: followLinks),
      stat: fs.stat,
      statSync: fs.statSync,
      fseIdentical: fs.identical,
      fseIdenticalSync: fs.identicalSync,
      fsWatchIsSupported: () => fs.isWatchSupported,
      socketConnect: (host, port, {sourceAddress, sourcePort = 0, timeout}) => sockets.connect(host, port),
      socketStartConnect: (host, port, {sourceAddress, sourcePort = 0, timeout}) async =>
          io.ConnectionTask.fromSocket(sockets.connect(host, port), () {}),
      serverSocketBind: (host, port, {backlog = 0, shared = false, v6Only = false}) async {
        if (inUsePorts.contains(port)) {
          throw io.SocketException('Address already in use');
        }
        final socket = FakeServerSocket(await _lookupAddress(host), port, this);
        return socket;
      },
      stdin: () => stdin,
      stdout: () => FakeStdout(stdout.sink, hasTerminal: stdoutHasTerminal),
      stderr: () => FakeStdout(stderr.sink),
      // ignore: sdk_version_since
      exit: (e) {
        _exitCode = e;
        throw Exception('Exit called.');
      },
    );
  }

  Future<io.InternetAddress> _lookupAddress(dynamic host) async {
    return host is io.InternetAddress ? host : (await io.InternetAddress.lookup(host.toString())).first;
  }

  Future<void> tearDown() async {
    _serverSocketsController.close();
  }
}

class MockSockets extends Mock {
  Future<io.Socket> connect(dynamic host, int port) {
    return super.noSuchMethod(Invocation.method(#connect, [host, port])) as Future<io.Socket>;
  }
}

class FakeProcess extends Mock implements io.Process {
  FakeProcess();

  FakeProcess.sync({int exitCode = 0, String stdout = '', String stderr = ''}) {
    _exitCode.complete(exitCode);
    _stdout.add(stdout);
    _stderr.add(stderr);
  }

  final Completer<int> _exitCode = Completer<int>();
  final _stdout = StreamController<String>();
  final _stderr = StreamController<String>();

  void writeStdout(String s) => _stdout.add('$s\n');
  void writeStderr(String s) => _stderr.add('$s\n');

  void exit(int code) {
    _exitCode.complete(code);
  }

  @override
  Future<int> get exitCode => _exitCode.future;

  @override
  Stream<List<int>> get stdout => _stdout.stream.transform(utf8.encoder);

  @override
  Stream<List<int>> get stderr => _stderr.stream.transform(utf8.encoder);

  // Implement other members as needed or let Mock handle them (throwing/returning null)
  // For basic create/serve/build we mostly need exitCode, stdout, stderr and maybe stdin.
  @override
  IOSink get stdin => IOSink(StreamController<List<int>>().sink);

  bool killed = false;

  @override
  int get pid => 12345;

  @override
  bool kill([io.ProcessSignal signal = io.ProcessSignal.sigterm]) {
    killed = true;
    if (!_exitCode.isCompleted) _exitCode.complete(1);
    return true;
  }
}

class MockProcessRunner extends Mock implements ProcessRunner {}

class FakeStdout implements io.Stdout {
  FakeStdout(this.sink, {this.hasTerminal = false});

  final IOSink sink;

  @override
  final bool hasTerminal;

  @override
  io.IOSink get nonBlocking => sink;

  @override
  bool get supportsAnsiEscapes => false;

  @override
  int get terminalColumns => hasTerminal ? 80 : throw io.StdoutException('terminalColumns not supported');

  @override
  int get terminalLines => hasTerminal ? 24 : throw io.StdoutException('terminalLines not supported');

  @override
  Encoding get encoding => sink.encoding;
  @override
  set encoding(Encoding encoding) => sink.encoding = encoding;

  @override
  String get lineTerminator => io.stdout.lineTerminator;
  @override
  set lineTerminator(String lineTerminator) => io.stdout.lineTerminator = lineTerminator;

  @override
  void add(List<int> data) => sink.add(data);

  @override
  void addError(Object error, [StackTrace? stackTrace]) => sink.addError(error, stackTrace);

  @override
  Future<dynamic> addStream(Stream<List<int>> stream) => sink.addStream(stream);

  @override
  Future<dynamic> close() => sink.close();

  @override
  Future<dynamic> get done => sink.done;

  @override
  Future<dynamic> flush() => sink.flush();

  @override
  void write(Object? object) => sink.write(object);

  @override
  void writeAll(Iterable<dynamic> objects, [String sep = '']) => sink.writeAll(objects, sep);

  @override
  void writeCharCode(int charCode) => sink.writeCharCode(charCode);

  @override
  void writeln([Object? object = '']) => sink.writeln(object);
}

class FakeIOSink implements StreamConsumer<List<int>> {
  FakeIOSink();

  late final StreamQueue<String> queue = StreamQueue<String>(
    _controller.stream.transform(utf8.decoder).transform(LineSplitter()),
  );

  final _controller = StreamController<List<int>>();

  Stream<List<int>> get reverse => _controller.stream;

  @override
  Future<dynamic> addStream(Stream<List<int>> stream) {
    return _controller.addStream(stream);
  }

  @override
  Future<dynamic> close() {
    return _controller.close();
  }

  late final io.IOSink sink = IOSink(this);
}

class FakeStdin extends Stream<List<int>> implements io.Stdin {
  final List<String> _lines = [];
  final StreamController<List<int>> _controller = StreamController<List<int>>();

  void addLine(String line) {
    _lines.add(line);
    _controller.add(utf8.encode('$line\n'));
  }

  /// Emulates the Windows console, where [lineMode] can only be disabled while
  /// [echoMode] is disabled, and [echoMode] can only be enabled while
  /// [lineMode] is enabled.
  bool windowsTerminalModes = false;

  /// Emulates a device that isn't a terminal although [hasTerminal] says so,
  /// such as `/dev/null`. Its terminal modes can neither be read nor set.
  bool terminalModesUnsupported = false;

  bool _echoMode = true;
  bool _lineMode = true;

  @override
  bool get echoMode {
    if (terminalModesUnsupported) {
      throw const io.StdinException('Error getting terminal echo mode');
    }
    return _echoMode;
  }

  @override
  set echoMode(bool value) {
    if (terminalModesUnsupported) {
      throw const io.StdinException('Error setting terminal echo mode');
    }
    if (windowsTerminalModes && value && !_lineMode) {
      throw const io.StdinException('Error setting terminal echo mode');
    }
    _echoMode = value;
  }

  @override
  bool echoNewlineMode = false;

  @override
  bool get lineMode {
    if (terminalModesUnsupported) {
      throw const io.StdinException('Error getting terminal line mode');
    }
    return _lineMode;
  }

  @override
  set lineMode(bool value) {
    if (terminalModesUnsupported) {
      throw const io.StdinException('Error setting terminal line mode');
    }
    if (windowsTerminalModes && !value && _echoMode) {
      throw const io.StdinException('Error setting terminal line mode');
    }
    _lineMode = value;
  }

  void addBytes(List<int> bytes) {
    _controller.add(bytes);
  }

  bool hasTerminalOverride = false;

  @override
  bool get hasTerminal => hasTerminalOverride;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return _controller.stream.listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  }

  @override
  int readByteSync() {
    if (_lines.isEmpty) {
      throw io.StdinException('No more lines to read');
    }
    final line = _lines[0];
    if (line.isEmpty) {
      _lines.removeAt(0);
      return '\n'.codeUnitAt(0);
    }
    _lines[0] = line.substring(1);
    return line.codeUnitAt(0);
  }

  @override
  String? readLineSync({Encoding encoding = io.systemEncoding, bool retainNewlines = false}) {
    if (_lines.isEmpty) {
      throw io.StdinException('No more lines to read');
    }
    final line = _lines.removeAt(0);
    return line;
  }

  @override
  bool get supportsAnsiEscapes => false;
}

StreamMatcher emitsWithTimeout(
  dynamic matcher, {
  Duration timeout = const Duration(seconds: 5),
}) {
  final streamMatcher = matcher is StreamMatcher ? matcher : emits(matcher);
  return StreamMatcher((queue) async {
    try {
      return await streamMatcher.matchQueue(queue).timeout(timeout);
    } on TimeoutException {
      return 'timed out after ${timeout.inSeconds} seconds';
    }
  }, '${streamMatcher.description} with timeout ${timeout.inSeconds}s');
}

StreamMatcher emitsInOrderWithTimeout(
  Iterable<dynamic> matchers, {
  Duration timeout = const Duration(seconds: 5),
}) => emitsWithTimeout(emitsInOrder(matchers), timeout: timeout);
