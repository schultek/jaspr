// Ported from flutter_scene (https://github.com/bdero/flutter_scene).
// Copyright (c) 2023 Brandon DeRosier. See THIRD_PARTY_NOTICES.md for the license.

import 'dart:async';
import 'dart:typed_data';

import 'package:jaspr/jaspr.dart';
import 'package:meta/meta.dart' show internal;
import 'package:scene3d/scene.dart' hide Component;

import 'engine/fetch_stub.dart' if (dart.library.js_interop) 'engine/fetch_web.dart';
import 'scene_nodes.dart';
import 'scene_view.dart';

/// Describes where a [SceneModel] loads its model bytes from.
///
/// The component diffs sources by
/// [cacheKey], so rebuilding with an equal-keyed source does not reload.
/// Built-in sources are [UrlModelSource] and [MemoryModelSource]; apps
/// with custom transports (network, local cache) subclass this or download
/// bytes themselves and wrap them in a [MemoryModelSource].
abstract class SceneModelSource {
  const SceneModelSource();

  /// Identifies the model. A rebuild whose source has the same key keeps the
  /// loaded model; a different key discards it and loads the new source.
  String get cacheKey;

  /// Loads the model's `.glb` bytes.
  Future<Uint8List> load();

  /// Loads and imports the model, producing the shared template node tree.
  ///
  /// The default imports [load]'s bytes as a `.glb`. Override to import
  /// through another pipeline (or, in tests, to produce a hand-built tree
  /// with no GPU).
  Future<Node> createNode() async => Node.fromGlbBytes(await load());
}

/// Loads a `.glb` file from a URL, such as a file in the `web/` directory of the site.
class UrlModelSource extends SceneModelSource {
  /// Creates a source for the `.glb` file at [url].
  const UrlModelSource(this.url);

  /// The URL of the file. A relative URL resolves against the base URL of the document.
  final String url;

  @override
  String get cacheKey => 'url:$url';

  @override
  Future<Uint8List> load() => fetchBytes(url);
}

/// Loads a model that the builder of this package converted ahead of time.
///
/// It loads faster than the `.glb` file, since the browser doesn't have to convert it first.
/// By default, the builder converts every `.glb` file in the `assets/` directory of the site.
class BuiltModelSource extends SceneModelSource {
  /// Creates a source for the model built from the file at [path].
  const BuiltModelSource(this.path);

  /// The path of the source file relative to the package root, such as `assets/shoe.glb`.
  final String path;

  @override
  String get cacheKey => 'built:$path';

  @override
  Future<Uint8List> load() => throw UnsupportedError('A built model has no .glb bytes.');

  @override
  Future<Node> createNode() => loadScene(path);
}

/// Wraps already-loaded `.glb` bytes, for models fetched by the app (a
/// network download, a local cache, generated content).
///
/// [key] must uniquely identify the bytes; the component reloads when the key
/// changes, not when the buffer instance does. The buffer stays referenced
/// while the component is mounted, since an unmount/remount cycle re-imports
/// from it after the shared template is evicted.
class MemoryModelSource extends SceneModelSource {
  const MemoryModelSource(this.bytes, {required this.key});

  /// The `.glb` file contents.
  final Uint8List bytes;

  /// Uniquely identifies [bytes] for diffing.
  final String key;

  @override
  String get cacheKey => 'memory:$key';

  @override
  Future<Uint8List> load() async => bytes;
}

/// Declares the playback state of one of a [SceneModel]'s imported
/// animations.
///
/// An immutable value: rebuild with different values and the component applies
/// the differences to the underlying [AnimationClip] as plain property
/// writes, so [weight] and [speed] can be driven by ordinary Flutter
/// animations (a `TweenAnimationBuilder` cross-fading two clips' weights,
/// for example). Clips for the same [name] persist across rebuilds; a spec
/// that disappears from [SceneModel.animations] stops its clip.
///
/// A one-shot spec ([loop] false) whose [playing] flips from false to true
/// restarts from the beginning; a looping spec resumes.
@immutable
class SceneAnimationSpec {
  const SceneAnimationSpec(
    this.name, {
    this.playing = true,
    this.loop = true,
    this.weight = 1.0,
    this.speed = 1.0,
  });

  /// The imported animation's name.
  final String name;

  /// Whether the clip advances. Pausing keeps the current playback time.
  final bool playing;

  /// Whether the clip wraps at the end instead of pausing.
  final bool loop;

  /// Blend weight in `[0, 1]`; clips driving the same node property are
  /// weight-blended and normalized by the engine when their sum exceeds one.
  final double weight;

  /// Playback rate multiplier (negative plays in reverse).
  final double speed;

  @override
  bool operator ==(Object other) =>
      other is SceneAnimationSpec &&
      other.name == name &&
      other.playing == playing &&
      other.loop == loop &&
      other.weight == weight &&
      other.speed == speed;

  @override
  int get hashCode => Object.hash(name, playing, loop, weight, speed);
}

/// Applies [SceneAnimationSpec]s to a model root's animation clips: creates
/// clips lazily by name, diffs spec fields onto them, and stops clips whose
/// specs disappear. Kept separate from the component so it is testable without
/// a GPU import.
@internal
class SceneAnimationBinder {
  final Map<String, AnimationClip> _clips = {};
  final Set<String> _warnedUnknown = {};
  Map<String, SceneAnimationSpec> _applied = const {};
  Node? _modelRoot;

  /// The clips created so far, keyed by animation name.
  Map<String, AnimationClip> get clips => Map.unmodifiable(_clips);

  /// Targets [modelRoot] (or null to unbind), clearing all clip state.
  void bind(Node? modelRoot) {
    _modelRoot = modelRoot;
    _clips.clear();
    _warnedUnknown.clear();
    _applied = const {};
  }

  /// Diffs [specs] against the previously applied set.
  void apply(List<SceneAnimationSpec> specs) {
    final root = _modelRoot;
    if (root == null) return;
    final wanted = {for (final spec in specs) spec.name};
    for (final entry in _clips.entries) {
      if (!wanted.contains(entry.key)) {
        // Stopping is not enough: the player blends every registered clip
        // regardless of playing, so a lingering clip would keep posing the
        // model at its first frame and dilute the remaining weights.
        entry.value.stop();
        root.removeAnimationClip(entry.value);
      }
    }
    _clips.removeWhere((name, _) => !wanted.contains(name));
    for (final spec in specs) {
      var clip = _clips[spec.name];
      if (clip == null) {
        final animation = root.findAnimationByName(spec.name);
        if (animation == null) {
          if (_warnedUnknown.add(spec.name)) {
            print(
              'SceneModel: unknown animation "${spec.name}" (available: '
              '${root.parsedAnimations.map((a) => a.name).toList()}).',
            );
          }
          continue;
        }
        clip = root.createAnimationClip(animation);
        _clips[spec.name] = clip;
      }
      final previous = _applied[spec.name];
      clip.loop = spec.loop;
      clip.weight = spec.weight;
      clip.playbackTimeScale = spec.speed;
      if (spec.playing) {
        // A one-shot re-triggered after finishing (or after an explicit
        // pause) restarts; a looping clip just resumes.
        final restarted = previous != null && !previous.playing;
        if (restarted && !spec.loop) {
          clip.replay();
        } else {
          clip.play();
        }
      } else {
        clip.pause();
      }
    }
    _applied = {for (final spec in specs) spec.name: spec};
  }
}

/// Ties a [SceneModel]'s load into an enclosing view's reveal gate (the
/// `loading`/`warmUp` machinery): [register] arms a completer against the
/// gate group once, and [settle] resolves it, so a gated [SceneView] stays
/// on its loading component until declarative models are mounted.
///
/// [settle] only completes the gate when called for the generation that is
/// still current. Without that check, a load whose source changed while it
/// was still in flight could have its stale, superseded attempt complete
/// the gate in a `finally` block after the fact, revealing (or warming up)
/// the view before the replacement load that the component actually settled on
/// has finished. [forceSettle] (used on dispose, where no later generation
/// will ever run) completes it unconditionally.
///
/// Kept separate from the component so this generation-safety invariant is
/// testable without a GPU-backed [Scene].
@internal
class SceneModelLoadGate {
  Completer<void>? _completer;
  bool _armed = false;

  /// Arms the gate against [group] the first time this is called; later
  /// calls no-op, matching the once-only "first load" gate contract. A null
  /// [group] (no enclosing gated view) also no-ops. [alreadySettled] marks
  /// the gate complete immediately, for a load that resolved before the
  /// gate was armed (a warm cache).
  void register(ResourceGroup? group, {required bool alreadySettled}) {
    if (_armed) return;
    _armed = true;
    if (group == null) return;
    final completer = Completer<void>();
    _completer = completer;
    if (alreadySettled) completer.complete();
    group.add(completer.future);
  }

  /// Completes the gate if [generation] is still [currentGeneration];
  /// otherwise a stale generation's completion is silently dropped.
  void settle(int generation, int currentGeneration) {
    if (generation != currentGeneration) return;
    forceSettle();
  }

  /// Completes the gate unconditionally (idempotent).
  void forceSettle() {
    final completer = _completer;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }
}

/// A refcounted template per [SceneModelSource.cacheKey]: bytes are loaded
/// and imported once, and each [SceneModel] instance mounts a [Node.clone]
/// of the shared template (geometry, textures, and materials stay shared;
/// primitives, skins, and the variants component are per instance). The
/// entry is evicted when the last user releases it.
///
/// [acquire] returns a lease tied to the specific entry it incremented, not
/// just the cache key: after a hot-reload evict + reacquire, an older lease
/// and the current entry can share a cache key while being different
/// objects, and a release must not decrement (or evict) whichever entry a
/// later acquire happened to install under that key.
class _ModelTemplateCache {
  static final Map<String, _ModelTemplateEntry> _entries = {};

  static _ModelTemplateLease acquire(SceneModelSource source) {
    final cacheKey = source.cacheKey;
    final entry = _entries.putIfAbsent(cacheKey, () {
      final newEntry = _ModelTemplateEntry();
      newEntry.template = _import(source, cacheKey, newEntry);
      return newEntry;
    });
    entry.refCount++;
    return _ModelTemplateLease._(entry, cacheKey);
  }

  static Future<Node> _import(
    SceneModelSource source,
    String cacheKey,
    _ModelTemplateEntry entry,
  ) async {
    try {
      return await source.createNode();
    } catch (_) {
      // Evict so a later mount retries instead of caching the failure. Only
      // if this entry is still the one installed for the key: a hot reload
      // may have already evicted and reacquired it, and that replacement
      // must not be torn down by this stale import's failure.
      if (identical(_entries[cacheKey], entry)) {
        _entries.remove(cacheKey);
      }
      rethrow;
    }
  }

  static void release(_ModelTemplateLease lease) {
    final entry = lease._entry;
    entry.refCount--;
    if (entry.refCount <= 0 && identical(_entries[lease._cacheKey], entry)) {
      _entries.remove(lease._cacheKey);
    }
  }
}

/// An [_ModelTemplateCache.acquire] handle bound to the entry it
/// incremented, so [_ModelTemplateCache.release] always affects that same
/// entry even if the cache has since evicted and reacquired a different one
/// under the same cache key.
class _ModelTemplateLease {
  _ModelTemplateLease._(this._entry, this._cacheKey);
  final _ModelTemplateEntry _entry;
  final String _cacheKey;
  Future<Node> get template => _entry.template;
}

class _ModelTemplateEntry {
  late final Future<Node> template;
  int refCount = 0;
}

/// A declarative imported model: loads a `.glb` and mounts it as a node.
///
/// The component owns a wrapper [Node] carrying the transform props; the
/// imported content attaches under it when loading completes. While loading,
/// [placeholder] (a scene-component builder, not 2D UI) is mounted in its
/// place; on failure, [error] is mounted instead. For a single reveal of a
/// whole scene, prefer gating the enclosing [SceneView] with its `loading`
/// arguments over per-model placeholders.
///
/// [variant] selects a named `KHR_materials_variants` material variant, and
/// can change on rebuild for interactive switching (a product configurator).
/// Null keeps the model's default materials.
///
/// [animations] declares which imported animations play and how (see
/// [SceneAnimationSpec]); rebuilding with changed specs applies the
/// differences to the underlying clips.
///
/// Models are cached and shared: components whose sources have equal cache keys
/// load and import once, and each mounts its own clone of the shared
/// template (geometry, textures, and materials stay shared on the GPU). The
/// template is evicted when the last component using it unmounts.
///
/// ```dart
/// SceneModel(
///   'models/shoe.glb',
///   variant: selectedColorway,
///   animations: [SceneAnimationSpec('Spin', speed: 0.5)],
///   position: Vector3(0, 1, 0),
/// )
/// ```
class SceneModel extends SceneNodeBase {
  /// Loads the `.glb` file at [url].
  ///
  /// Not const because the source is derived; use [SceneModel.from] with a
  /// const [UrlModelSource] when const construction matters.
  SceneModel(
    String url, {
    super.key,
    this.variant,
    this.animations = const [],
    this.placeholder,
    this.error,
    this.onLoaded,
    super.name,
    super.position,
    super.rotation,
    super.scale,
    super.transform,
    super.visible,
    super.components,
    super.controller,
    super.children,
  }) : source = UrlModelSource(url);

  /// Loads the model from an explicit [SceneModelSource].
  const SceneModel.from(
    this.source, {
    super.key,
    this.variant,
    this.animations = const [],
    this.placeholder,
    this.error,
    this.onLoaded,
    super.name,
    super.position,
    super.rotation,
    super.scale,
    super.transform,
    super.visible,
    super.components,
    super.controller,
    super.children,
  });

  /// Clears the shared model template cache (tests only).
  @visibleForTesting
  static void debugClearModelTemplateCache() => _ModelTemplateCache._entries.clear();

  /// Where the model bytes come from. Diffed by [SceneModelSource.cacheKey].
  final SceneModelSource source;

  /// The animations to play, declared by name. See [SceneAnimationSpec].
  final List<SceneAnimationSpec> animations;

  /// The `KHR_materials_variants` variant to select, or null for the
  /// model's default materials. Unknown names log a warning and keep the
  /// defaults.
  final String? variant;

  /// Builds scene components mounted while the model loads.
  final Component Function(BuildContext context)? placeholder;

  /// Builds scene components mounted when loading fails.
  final Component Function(BuildContext context, Object error)? error;

  /// Called with the imported model root after it mounts. Use it to reach
  /// imported content imperatively (play animations, look up nodes).
  final void Function(Node modelRoot)? onLoaded;

  @override
  State<SceneModel> createState() => _SceneModelState();
}

class _SceneModelState extends State<SceneModel> with SceneNodeLifecycle<SceneModel> {
  Node? _modelRoot;
  Object? _loadError;
  int _loadGeneration = 0;
  _ModelTemplateLease? _heldTemplateLease;
  bool _warnedUnknownVariant = false;
  final SceneAnimationBinder _animations = SceneAnimationBinder();

  // Ties this component's load into the enclosing SceneView's reveal gate (the
  // loading/warmUp machinery), so a gated view stays on its loading component
  // until declarative models are mounted. Registered once, on first build.
  final SceneModelLoadGate _loadGate = SceneModelLoadGate();

  @override
  List<Component> get sceneChildren => [
    ...component.children,
    if (_modelRoot == null && _loadError == null && component.placeholder != null)
      Builder(builder: component.placeholder!),
    if (_loadError != null && component.error != null)
      Builder(builder: (context) => component.error!(context, _loadError!)),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    final source = component.source;
    final lease = _ModelTemplateCache.acquire(source);
    try {
      final template = await lease.template;
      if (!mounted || generation != _loadGeneration) {
        _ModelTemplateCache.release(lease);
        return;
      }
      // Each component mounts its own clone of the shared template; heavy GPU
      // resources stay shared, primitives/skins are per instance, and
      // components come along through Component.cloneFor plus the variants
      // rebind.
      final modelRoot = template.clone();
      // The engine keeps this internal, but a clone has no material variants without it.
      // ignore: invalid_use_of_internal_member
      MaterialsVariantsComponent.rebindClone(template, modelRoot);
      node.add(modelRoot);
      _heldTemplateLease = lease;
      setState(() {
        _modelRoot = modelRoot;
        _loadError = null;
      });
      _applyVariant();
      _animations.bind(modelRoot);
      _animations.apply(component.animations);
      component.onLoaded?.call(modelRoot);
    } catch (e) {
      // A throw before the handoff to _heldTemplateLease means nothing else
      // will ever release this lease (_import's evict only removes the
      // entry, never this refcount). A throw after the handoff (post-mount
      // work like an onLoaded callback) lands here too, and there dispose
      // releases the held lease, so releasing again would double-count a
      // shared entry.
      if (!identical(_heldTemplateLease, lease)) {
        _ModelTemplateCache.release(lease);
      }
      if (!mounted || generation != _loadGeneration) {
        return;
      }
      setState(() => _loadError = e);
    } finally {
      // Only the generation that is still current settles the once-only
      // gate: a stale generation finishing after a source change (or
      // dispose, which bumps the generation itself) must not complete the
      // gate on the current generation's behalf and reveal the view early.
      _loadGate.settle(generation, _loadGeneration);
    }
  }

  void _registerLoadGate(BuildContext context) {
    final group = SceneScope.maybeOf(context)?.childLoads;
    // Already-settled loads (a warm cache) register a completed future, so
    // the gate never waits on them.
    _loadGate.register(
      group,
      alreadySettled: _modelRoot != null || _loadError != null,
    );
  }

  void _releaseTemplate() {
    final held = _heldTemplateLease;
    if (held != null) {
      _ModelTemplateCache.release(held);
      _heldTemplateLease = null;
    }
  }

  void _resetModel() {
    _loadGeneration++;
    final modelRoot = _modelRoot;
    if (modelRoot != null) {
      node.remove(modelRoot);
    }
    _releaseTemplate();
    _animations.bind(null);
    _modelRoot = null;
    _loadError = null;
  }

  @override
  void dispose() {
    _resetModel();
    // Unconditional: disposal means no later generation will ever run to
    // settle the gate itself, so it must complete now regardless of which
    // generation was in flight.
    _loadGate.forceSettle();
    super.dispose();
  }

  void _applyVariant() {
    final modelRoot = _modelRoot;
    if (modelRoot == null) return;
    final variant = component.variant;
    for (final variants in MaterialsVariantsComponent.allOf(modelRoot)) {
      if (variant != null && !variants.variants.contains(variant)) {
        if (!_warnedUnknownVariant) {
          _warnedUnknownVariant = true;
          print(
            'SceneModel: unknown material variant "$variant" '
            '(available: ${variants.variants}); keeping defaults.',
          );
        }
        variants.select(null);
        continue;
      }
      variants.select(variant);
    }
  }

  @override
  void didUpdateComponent(SceneModel oldComponent) {
    super.didUpdateComponent(oldComponent);
    didUpdateProps(oldComponent);
    if (component.source.cacheKey != oldComponent.source.cacheKey) {
      setState(_resetModel);
      _load();
      return;
    }
    if (component.variant != oldComponent.variant) {
      _warnedUnknownVariant = false;
      _applyVariant();
    }
    if (!_listEquals(component.animations, oldComponent.animations)) {
      _animations.apply(component.animations);
    }
  }

  @override
  Component build(BuildContext context) {
    _registerLoadGate(context);
    return buildHost(context);
  }
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
