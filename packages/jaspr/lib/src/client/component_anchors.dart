import 'dart:async';
import 'dart:convert';

import 'package:universal_web/web.dart' as web;

import '../../client.dart';
import '../dom/styles/styles.dart';
import '../dom/validator.dart';

sealed class ComponentAnchor {
  ComponentAnchor(this.name, this.key, this.startNode);

  final String name;
  final String key;
  final web.Node startNode;
  late final web.Node endNode;
}

class ClientComponentAnchor extends ComponentAnchor {
  ClientComponentAnchor._(super.name, super.key, super.startNode, this.data, this.apply);

  final String? data;
  final String? apply;
  ClientBuilder? _builder;
  VoidCallback? _onResolved;
  bool Function()? _isMounted;
  final List<ServerComponentAnchor> serverAnchors = [];

  List<_ApplyData> get _decodedApplyParams {
    if (apply case final rawApply?) {
      final unescaped = const DomValidator().unescapeMarkerText(rawApply);
      final list = jsonDecode(unescaped) as List;
      return [
        for (final item in list) _ApplyData.fromMap(item as Map<String, dynamic>),
      ];
    }
    return const [];
  }

  /// The decoded parameters for this client component.
  Map<String, Object?> get _decodedParameters {
    if (data case final rawData?) {
      final unescapedData = const DomValidator().unescapeMarkerText(rawData);
      return jsonDecode(unescapedData) as Map<String, Object?>;
    }

    return const {};
  }

  void _setBuilder(FutureOr<ClientBuilder> builder) {
    if (builder is Future<ClientBuilder>) {
      builder
          .then((resolvedBuilder) {
            _builder = resolvedBuilder;
            _onResolved?.call();
          })
          .onError((error, stackTrace) {
            if (_isMounted?.call() ?? true) {
              print("Error loading client component '$name': $error");
            }
          });
    } else {
      _builder = builder;
    }
  }

  Component _build(ClientBuilder clientBuilder) {
    final clientParameters = ClientParams(_decodedParameters, serverAnchors);
    var component = clientBuilder(clientParameters);

    for (final apply in _decodedApplyParams) {
      component = Component.apply(
        target: apply.target,
        id: apply.id,
        classes: apply.classes,
        styles: apply.styles != null ? Styles(raw: apply.styles) : null,
        attributes: apply.attributes,
        child: component,
      );
    }

    return component;
  }

  Component build() {
    Component? builtComponent;
    return StatefulBuilder(
      key: _ClientAnchorKey(key),
      builder: (context, setState) {
        if (_builder case final clientBuilder?) {
          _onResolved = null;
          _isMounted = null;
          return builtComponent ??= _build(clientBuilder);
        }

        _isMounted = () => context.mounted;
        _onResolved = () {
          if (context.mounted) {
            setState(() {});
          }
        };

        return ChildSlot.preserveContent();
      },
    );
  }

  ChildSlot createSlot() {
    return ChildSlot.between(
      key: UniqueKey(),
      start: startNode,
      end: endNode,
      child: build(),
    );
  }
}

/// A global key for a client component anchor, compared by its string value.
///
/// Anchor keys are rebuilt as new strings each time
/// markers are extracted, such as on reloads,
/// so [GlobalObjectKey] can't be used, as it compares with [identical],
/// which only matches equal strings when compiled with dart2js.
final class _ClientAnchorKey extends GlobalKey {
  const _ClientAnchorKey(this.value) : super.constructor();

  /// The string whose value is used by this key's [operator==].
  final String value;

  @override
  bool operator ==(Object other) => other is _ClientAnchorKey && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => '[_ClientAnchorKey $value]';
}

class ServerComponentAnchor extends ComponentAnchor {
  ServerComponentAnchor(super.name, super.key, super.startNode);

  final List<ClientComponentAnchor> clientAnchors = [];

  Component build() {
    final List<web.Node> nodes = [];

    web.Node? curr = startNode;
    while (curr != null && curr != endNode) {
      final next = curr.nextSibling;
      nodes.add(curr);
      curr = next;
    }
    nodes.add(endNode);

    return SlottedChildView.withNodes(nodes: nodes, slots: [for (final client in clientAnchors) client.createSlot()]);
  }
}

class ServerComponent extends Component {
  ServerComponent(this.serverComponents, this.name, {super.key});

  final List<ServerComponentAnchor> serverComponents;
  final String name;

  @override
  Element createElement() => ServerComponentElement(this);
}

class ServerComponentElement extends BuildableElement {
  ServerComponentElement(ServerComponent super.component);

  Component? serverComponentChild;

  @override
  void didMount() {
    final widget = component as ServerComponent;
    final index = widget.serverComponents.indexWhere((a) => a.name == widget.name);
    if (index != -1) {
      serverComponentChild = widget.serverComponents.removeAt(index).build();
    } else {
      binding.reportBuildError(
        this,
        'Warning: Server component ${widget.name} was mounted more times than it was rendered on the server.',
        StackTrace.current,
      );
    }

    super.didMount();
  }

  @override
  Component build() {
    if (serverComponentChild case final c?) {
      return c;
    }
    return Component.empty();
  }
}

final _clientStartRegex = RegExp(
  '^${DomValidator.clientMarkerPrefixRegex}(\\S+)(?:\\s+#(\\S*))?(?:\\s+data<([^>]*)>)?(?:\\s+apply<([^>]*)>)?\$',
);
final _clientEndRegex = RegExp('^/${DomValidator.clientMarkerPrefixRegex}(\\S+)\$');

final _serverStartRegex = RegExp('^s${DomValidator.clientMarkerPrefixRegex}(\\d+)(?:\\s+#(\\S*))?\$');
final _serverEndRegex = RegExp('^/s${DomValidator.clientMarkerPrefixRegex}(\\d+)\$');

FutureOr<ClientBuilder> getClientByName(String name) {
  final clients = Jaspr.clients;
  assert(clients.containsKey(name), "No client component registered with name '$name'.");
  return clients[name]!.loadedBuilder;
}

List<ClientComponentAnchor> extractAnchors({List<web.Node>? nodes}) {
  nodes ??= [?web.document.body];

  final List<ComponentAnchor> anchors = [];
  final List<ClientComponentAnchor> clientAnchors = [];
  final Map<String, int> clientKeyCounters = {};

  web.Comment? currNode;
  for (final rootNode in nodes) {
    final iterator = web.document.createNodeIterator(rootNode, 128 /* NodeFilter.SHOW_COMMENT */);

    while ((currNode = iterator.nextNode() as web.Comment?) != null) {
      final value = currNode!.nodeValue;
      if (value == null) continue;

      // Find client start anchor.
      if (_clientStartRegex.firstMatch(value) case final match?) {
        assert(
          anchors.isEmpty || anchors.last is ServerComponentAnchor,
          'Found directly nested client component anchor, which is not allowed.',
        );

        final name = match.group(1)!;
        final key = match.group(2);
        final data = match.group(3);
        final apply = match.group(4);

        // The short name in the HTML can move to another library after a hot reload.
        final id = kDebugMode ? Jaspr.clients[name]?.libraryId ?? name : name;
        final resolvedKey = key != null
            ? '@$id#$key'
            : (() {
                final count = clientKeyCounters[id] ?? 0;
                clientKeyCounters[id] = count + 1;
                return '@$id-${anchors.length}-$count';
              })();

        anchors.add(ClientComponentAnchor._(name, resolvedKey, currNode, data, apply));
        continue;
      }

      // Find client end anchor.
      if (_clientEndRegex.firstMatch(value) case final match?) {
        final name = match.group(1)!;
        assert(
          anchors.isNotEmpty && anchors.last.name == name,
          'Found client component end anchor without matching start anchor.',
        );

        final comp = anchors.removeLast() as ClientComponentAnchor;

        final start = comp.startNode;
        assert(start.parentNode == currNode.parentNode, 'Found client component anchors with different parent nodes.');

        comp.endNode = currNode;
        comp._setBuilder(getClientByName(name));

        if (!kDebugMode) {
          // Remove the data string.
          start.textContent = '${DomValidator.clientMarkerPrefix}${comp.name}';
        }

        if (anchors.isEmpty) {
          clientAnchors.add(comp);
        } else {
          (anchors.last as ServerComponentAnchor).clientAnchors.add(comp);
        }
        continue;
      }

      // Find server start anchor.
      if (_serverStartRegex.firstMatch(value) case final match?) {
        assert(anchors.isNotEmpty, 'Found non-nested server component anchor, which is not allowed.');
        assert(
          anchors.last is ClientComponentAnchor,
          'Found directly nested server component anchor, which is not allowed.',
        );

        final name = match.group(1)!;
        final key = match.group(2);

        final count = (anchors.last as ClientComponentAnchor).serverAnchors.length;
        final resolvedKey = key != null ? 's#$key' : 's-${anchors.length}-$count';

        anchors.add(ServerComponentAnchor(name, resolvedKey, currNode));

        continue;
      }

      // Find server end anchor.
      if (_serverEndRegex.firstMatch(value) case final match?) {
        final name = match.group(1)!;
        assert(
          anchors.isNotEmpty && anchors.last.name == name,
          'Found server component end anchor without matching start anchor.',
        );

        final comp = anchors.removeLast() as ServerComponentAnchor;

        final start = comp.startNode;
        assert(start.parentNode == currNode.parentNode, 'Found server component anchors with different parent nodes.');

        comp.endNode = currNode;

        assert(anchors.isNotEmpty, 'Found server component without ancestor client component.');
        (anchors.last as ClientComponentAnchor).serverAnchors.add(comp);

        continue;
      }
    }
  }

  return clientAnchors;
}

class _ApplyData {
  _ApplyData({required this.target, this.id, this.classes, this.styles, this.attributes});

  final ApplyTarget target;
  final String? id;
  final String? classes;
  final Map<String, String>? styles;
  final Map<String, String>? attributes;

  factory _ApplyData.fromMap(Map<String, dynamic> map) {
    return _ApplyData(
      target: map['t'] != null ? ApplyTarget.fromMap(map['t'] as Map<String, dynamic>) : ApplyTarget.anyChild,
      id: map['i'] as String?,
      classes: map['c'] as String?,
      styles: (map['s'] as Map?)?.cast<String, String>(),
      attributes: (map['a'] as Map?)?.cast<String, String>(),
    );
  }
}
