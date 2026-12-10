/// @docImport 'client_app.dart';
library;

import 'package:meta/meta.dart';
import 'package:universal_web/web.dart' as web;

import '../dom/type_checks.dart';
import '../framework/applied_dom_values.dart';
import '../framework/framework.dart';
import 'client_binding.dart';
import 'dom_render_object.dart';
import 'utils.dart';

/// A slot of a [SlottedChildView] that renders [child] into part of the view's DOM nodes.
///
/// The [child] hydrates the nodes already in that part,
/// and any nodes it doesn't reuse are removed.
abstract class ChildSlot extends Component {
  /// Initializes [key] for subclasses.
  const ChildSlot({super.key});

  /// Creates a slot that renders [child] as the content of
  /// the first element matching the CSS selector [query].
  ///
  /// Only elements nested in the view's nodes are searched,
  /// not the top-level nodes themselves.
  ///
  /// The [query] must match an element when the slot mounts.
  /// It can't rely on values that a [Component.apply] above the view adds,
  /// since they aren't always in place by then.
  /// Select the element by what it has without them instead.
  factory ChildSlot.fromQuery(String query, {required Component child, Key? key}) = _QueryChildSlot;

  /// Creates a slot that renders [child] between the [start] and [end] nodes,
  /// such as two comment markers.
  ///
  /// The [start] and [end] nodes must share a parent and be part of the view's nodes.
  factory ChildSlot.between({required web.Node start, required web.Node end, required Component child, Key? key}) =
      _RangeChildSlot;

  /// Returns a placeholder component that preserves a [ChildSlot]'s unhydrated DOM content.
  ///
  /// Can be used when the child is asynchronous and you want to preserve the DOM content
  /// while the child is loading.
  static Component preserveContent({Key? key}) => _PreserveContent(key: key);

  /// The component this slot renders.
  Component get child;

  /// Creates the render object that renders [child] into part of [parent]'s nodes.
  ChildSlotRenderObject createRenderObject(SlottedDomRenderObject parent);

  /// Whether this slot renders into the same DOM nodes as [oldComponent].
  ///
  /// A slot can't be updated with one that renders into different nodes,
  /// so give such slots different [key]s.
  bool canUpdate(ChildSlot oldComponent);

  @override
  Element createElement() => _ChildSlotElement(this);
}

/// A [ChildSlot] that attaches its child between two given DOM [start] and [end] nodes.
class _RangeChildSlot extends ChildSlot {
  const _RangeChildSlot({required this.start, required this.end, required this.child, super.key});

  final web.Node start;
  final web.Node end;
  @override
  final Component child;

  @override
  ChildSlotRenderObject createRenderObject(SlottedDomRenderObject parent) {
    return ChildSlotRenderObject.between(parent, start, end);
  }

  @override
  bool canUpdate(ChildSlot oldComponent) {
    return oldComponent is _RangeChildSlot && oldComponent.start == start && oldComponent.end == end;
  }
}

/// A [ChildSlot] that attaches its child to the first DOM element matching
/// the given CSS [query].
class _QueryChildSlot extends ChildSlot {
  const _QueryChildSlot(this.query, {required this.child, super.key});

  final String query;
  @override
  final Component child;

  web.Element? findTargetElement(SlottedDomRenderObject parent) {
    for (final node in parent._childNodes) {
      if (node.isElement) {
        final target = (node as web.Element).querySelector(query);
        if (target != null) {
          return target;
        }
      }
    }
    return null;
  }

  @override
  ChildSlotRenderObject createRenderObject(SlottedDomRenderObject parent) {
    final target = findTargetElement(parent);
    assert(target != null, 'No node found for query "$query" in ChildSlot.');
    return ChildSlotRenderObject(parent, target!);
  }

  @override
  bool canUpdate(ChildSlot oldComponent) {
    return oldComponent is _QueryChildSlot && oldComponent.query == query;
  }
}

class _ChildSlotElement extends MultiChildRenderObjectElement {
  _ChildSlotElement(ChildSlot super.component);

  /// The view that last owned this slot's render object.
  ///
  /// A removed render object loses its parent,
  /// so this tracks the old view until a
  /// keyed slot reactivates in a new one or unmounts.
  late _SlottedChildViewElement _view;

  @override
  void update(ChildSlot newComponent) {
    assert(
      newComponent.canUpdate(component as ChildSlot),
      'ChildSlot cannot be updated with a different slot.',
    );
    super.update(newComponent);
  }

  @override
  List<Component> buildChildren() {
    return [
      (component as ChildSlot).child,
    ];
  }

  @override
  ChildSlotRenderObject createRenderObject() {
    final parent = parentRenderObjectElement;
    assert(
      parent is _SlottedChildViewElement,
      'ChildSlot must be used as a direct child of SlottedChildView.',
    );
    final view = _view = parent as _SlottedChildViewElement;
    final slotObject = (component as ChildSlot).createRenderObject(view.renderObject as SlottedDomRenderObject);
    // A slot added after the view first rendered takes over nodes the view applied values to,
    // so release them before the child hydrates them.
    view._releaseSlotContent(slotObject);
    return slotObject;
  }

  @override
  void updateRenderObject(RenderObject renderObject) {}

  @override
  void activate() {
    super.activate();
    final view = parentRenderObjectElement as _SlottedChildViewElement;
    if (view != _view) {
      // A keyed slot keeps its render object when it moves to a new view,
      // so hand over the existing contents before its children reactivate.
      final slotObject = renderObject as ChildSlotRenderObject;
      (_view.renderObject as SlottedDomRenderObject)._slots.remove(slotObject);
      _view = view;
      view._releaseSlotContent(slotObject);
    }
  }

  @override
  void deactivate() {
    // Only the outermost departing slot releases inherited values. Its walk
    // includes nested slots and preserves applies introduced inside this slot.
    if (!_view._releasedByEnclosingSlot) {
      _view._releaseInheritedValues(this);
    }
    super.deactivate();
  }

  @override
  void unmount() {
    _view._reclaimSlot(renderObject as ChildSlotRenderObject);
    super.unmount();
  }
}

/// A component that takes over existing DOM nodes and renders its [slots] into parts of them.
///
/// The view hydrates only those parts while keeping a single component tree.
/// For example, [ClientApp] uses a view to hydrate each @client component
/// between its markers, leaving the rest of the server-rendered page untouched.
///
/// A [Component.apply] above the view also applies to the matching elements in its nodes.
class SlottedChildView extends Component {
  /// Creates a view that takes over the remaining unhydrated nodes of its parent element.
  SlottedChildView({required this.slots, super.key}) : nodes = null;

  /// Creates a view that takes over [nodes], which must share a parent.
  ///
  /// If [nodes] aren't already in the view's parent element, they're moved to the view's position.
  SlottedChildView.withNodes({required List<web.Node> this.nodes, required this.slots, super.key});

  /// The DOM nodes this view takes over,
  /// or `null` to take over the remaining unhydrated nodes of its parent element.
  ///
  /// Can't change when the view updates.
  final List<web.Node>? nodes;

  /// The slots that render components into parts of this view's nodes.
  final List<ChildSlot> slots;

  @override
  Element createElement() => _SlottedChildViewElement(this);
}

class _SlottedChildViewElement extends DomRenderObjectElement {
  _SlottedChildViewElement(SlottedChildView super.component);

  @override
  SlottedChildView get component => super.component as SlottedChildView;

  @override
  void update(SlottedChildView newComponent) {
    assert(
      newComponent.nodes == component.nodes,
      'SlottedChildView cannot be updated with different nodes.',
    );
    super.update(newComponent);
  }

  @override
  List<Component> buildChildren() => component.slots;

  @override
  RenderObject createRenderObject() {
    final parent = parentRenderObjectElement!.renderObject;
    // Render once the slots have mounted, when the view knows which contents are theirs.
    markNeedsRender();
    return SlottedDomRenderObject._fromNodes(component.nodes, parent as DomRenderObject);
  }

  bool _didHydrate = false;

  /// The values and listeners this view added to each of its static elements.
  final Map<web.Element, _StaticDomValues> _appliedParams = nodeMap();

  /// Whether a departing slot that encloses this view has
  /// already released the values from applies above that slot's view,
  /// both in this view's slots and on its static elements,
  /// leaving the values from applies within that slot in place.
  bool _releasedByEnclosingSlot = false;

  /// Removes the values that applies above this view contributed
  /// to the DOM elements rendered by [slot].
  ///
  /// A removed slot leaves its DOM in place,
  /// either for this view to take back as static content or for another view to take over,
  /// which tracks only the values it applies itself.
  /// Applies within the slot keep their values.
  ///
  /// As when a DOM component renders without an `open` attribute it had before,
  /// an applied `open` stays on a dialog or details element that a DOM component rendered.
  /// The browser sets that attribute too, such as for `showModal()`,
  /// and removing it from a modal dialog hides the dialog without closing it,
  /// which leaves the rest of the page inert.
  /// A nested view still takes back an `open` it added to a static element,
  /// unless that element is a dialog that has become modal since.
  ///
  /// A slot that reactivates instead, such as one moved with a global key,
  /// gets its values back without help: its DOM components depend on the inherited applies,
  /// so they render again when they reactivate,
  /// and rendering sets their attributes on the live DOM rather than diffing against a cache.
  void _releaseInheritedValues(_ChildSlotElement slot) {
    bool fromAboveView(ApplyParams param) => param.source == null || param.source!.depth < depth;

    void release(Element child) {
      if (child is DomElement) {
        final node = child.renderObject.node! as web.Element;
        final values = child.appliedValuesFrom(fromAboveView);
        if (values != null) {
          if (node.isHtmlDialogElement || node.isHtmlDetailsElement) values.attributes?.remove('open');
          values.removeFrom(node);
        }
      } else if (child is _SlottedChildViewElement) {
        child._appliedParams.release(from: fromAboveView);
        child._releasedByEnclosingSlot = true;
      }
      child.visitChildren(release);
    }

    slot.visitChildren(release);
  }

  /// Removes the values this view applied within the contents of [slot],
  /// so the slot's child can take them over.
  ///
  /// Looks up the elements in the slot rather than testing each tracked element,
  /// so adding many slots doesn't check the view's other elements again for each one.
  void _releaseSlotContent(ChildSlotRenderObject slot) {
    for (final root in slot._contentNodes) {
      if (_appliedParams.isEmpty) return;
      if (!root.isElement) continue;
      for (final element in _matches(root as web.Element, '*')) {
        _appliedParams.remove(element)?.removeFrom(element);
      }
    }
  }

  /// Applies the inherited params to [roots] and their descendants,
  /// except within the contents of the view's slots,
  /// which receive their params from the component tree instead.
  void _applyParams(SlottedDomRenderObject viewObject, Iterable<web.Node> roots, List<ApplyParams> params) {
    if (params.isEmpty) return;

    final isSlotted = _subtreeFilter([for (final slot in viewObject._slots) ...slot._contentNodes]);

    final targets = [
      for (final param in params.reversed)
        if (_selectorFor(param.target) case final selector?) (param: param, selector: selector),
    ];

    final viewParentNode = viewObject.firstChildNode?.parentNode;
    for (final root in roots) {
      if (!root.isElement || isSlotted(root)) continue;
      final isTopLevel = root.parentNode == viewParentNode;
      for (final (:param, :selector) in targets) {
        // Child targets only match the view's top-level nodes.
        if (param.target.onlyChildren && !isTopLevel) continue;
        for (final element in _matches(root as web.Element, selector, onlyRoot: param.target.onlyChildren)) {
          if (!isSlotted(element)) {
            (_appliedParams[element] ??= _StaticDomValues()).apply(element, param);
          }
        }
      }
    }
  }

  @override
  void updateRenderObject(SlottedDomRenderObject renderObject) {
    final params = inheritedDomParamsFor(renderObject);
    if (!_didHydrate && (component.nodes != null || params.isNotEmpty)) {
      _didHydrate = true;
      _hydrateInitialNodes(renderObject);
    }

    _appliedParams.release();
    _applyParams(renderObject, renderObject._childNodes, params);
  }

  /// Removes the values that the `data-j-apply` markers of this view's static elements record,
  /// which applies above the view added on the server, so the view can apply and track them itself.
  ///
  /// Markers within the slots are left alone, since the slots have mounted by then.
  /// A DOM component there has already rendered its own attributes over its element's,
  /// dropping the marker, and a nested view hydrates the markers of its own static elements.
  void _hydrateInitialNodes(SlottedDomRenderObject view) {
    final isSlotted = _subtreeFilter([for (final slot in view._slots) ...slot._contentNodes]);
    for (final root in view._childNodes) {
      if (!root.isElement || isSlotted(root)) continue;
      for (final node in _matches(root as web.Element, '[data-j-apply]')) {
        if (isSlotted(node)) continue;
        if (node.getAttribute('data-j-apply') case final marker?) {
          node.removeAttribute('data-j-apply');
          AppliedDomValues.decode(marker).removeFrom(node);
        }
      }
    }
  }

  /// The elements matching [selector] among [root] and,
  /// unless [onlyRoot] is `true`, its descendants.
  List<web.Element> _matches(web.Element root, String selector, {bool onlyRoot = false}) => [
    if (root.matches(selector)) root,
    if (!onlyRoot) ...root.querySelectorAll(selector).toIterable().cast<web.Element>(),
  ];

  /// Builds a CSS selector for [target], or returns `null` if no element can match.
  String? _selectorFor(ApplyTarget target) {
    if (target.tag == '' || (target.classes?.contains('') ?? false)) return null;

    final cssUtils = web.CSS;
    // Target fields are literal names, so escape them before using CSS selector syntax.
    final selector = [
      if (target.tag case final tag?) cssUtils.escape(tag),
      // Element.id is empty for both a missing and an explicitly empty id attribute.
      if (target.id case final id?) id.isEmpty ? ':is(:not([id]), [id=""])' : '#${cssUtils.escape(id)}',
      if (target.classes case final classes?)
        for (final c in classes) '.${cssUtils.escape(c)}',
    ].join();
    return selector.isEmpty ? '*' : selector;
  }

  @override
  void onReload() {
    _appliedParams.release();
    _didHydrate = false;
    super.onReload();
  }

  /// Takes back the nodes that removed slots leave behind
  /// as static content of this view.
  ///
  /// Removed slots are detached from the view and all unmount in the same pass,
  /// so the first one to unmount takes them all back at once.
  /// Taking them back one by one would index the remaining slots again for each.
  void _reclaimSlot(ChildSlotRenderObject slotObject) {
    // An inactive view unmounts along with the slot.
    if (!isActive) return;
    final viewObject = renderObject as SlottedDomRenderObject;
    // Already taken back with an earlier slot of this pass, or never attached, as after a reload.
    if (!viewObject._slots.contains(slotObject)) return;

    final removed = [
      for (final slot in viewObject._slots)
        if (slot == slotObject || slot.parent == null) slot,
    ];
    viewObject._slots.removeAll(removed);
    _applyParams(viewObject, [for (final slot in removed) ...slot._contentNodes], inheritedDomParamsFor(viewObject));
  }

  @override
  void activate() {
    super.activate();
    _releasedByEnclosingSlot = false;
  }

  @override
  void deactivate() {
    // Another view can take over these nodes in the same frame,
    // and it only tracks values that are missing when it applies them.
    if (!_releasedByEnclosingSlot) {
      _appliedParams.release();
    }
    super.deactivate();
  }

  @override
  void unmount() {
    if (_releasedByEnclosingSlot) {
      // Like the DOM components in a removed slot,
      // leave the values from applies within it in place, but stop listening.
      for (final values in _appliedParams.values) {
        values.clearEvents();
      }
      _appliedParams.clear();
    } else {
      _appliedParams.release();
    }
    super.unmount();
  }
}

extension on Map<web.Element, _StaticDomValues> {
  /// Removes and forgets the values and listeners this view applied,
  /// limited to those of the applies [from] accepts when given.
  void release({bool Function(ApplyParams)? from}) {
    removeWhere((element, values) {
      values.removeFrom(element, from);
      return values.isEmpty;
    });
  }
}

extension on AppliedDomValues {
  /// Removes these values from [element],
  /// along with any `class` or `style` attribute they leave empty.
  ///
  /// An `open` attribute stays on a modal dialog.
  /// Only `showModal()` makes a dialog modal, and it sets `open` itself,
  /// so the attribute is no longer the one these values record.
  /// Removing it would hide the dialog without closing it,
  /// which leaves the rest of the page inert.
  void removeFrom(web.Element element) {
    if (id != null && element.id == id) element.removeAttribute('id');
    if (classes case final names? when names.isNotEmpty) {
      for (final name in names) {
        // `remove` throws for an invalid token, such as an empty name from a malformed marker,
        // but the element can't have one, and `contains` doesn't throw.
        if (element.classList.contains(name)) element.classList.remove(name);
      }
      if (element.classList.length == 0) element.removeAttribute('class');
    }
    if (styles case final names? when names.isNotEmpty) {
      final style = element.inlineStyle;
      if (style != null) {
        for (final name in names) {
          style.removeProperty(name);
        }
        if (style.length == 0) {
          // Sync pending style changes before deleting the empty attribute.
          element.getAttribute('style');
          element.removeAttribute('style');
        }
      }
    }
    if (attributes case final names?) {
      for (final name in names) {
        if (name == 'open' && element.isHtmlDialogElement && element.matches(':modal')) continue;
        element.removeAttribute(name);
      }
    }
  }
}

extension on web.Element {
  web.CSSStyleDeclaration? get inlineStyle {
    if (isHtmlElement) return (this as web.HTMLElement).style;
    if (isSvgElement) return (this as web.SVGElement).style;
    return null;
  }
}

/// The values and listeners a view added to one of its static elements,
/// by the apply that added them, leaving out any the element already had,
/// so it removes only its own.
class _StaticDomValues {
  /// The values each apply added, in the order they were added.
  final List<({ApplyParams param, AppliedDomValues values})> _values = [];

  /// The listener for each event type, along with the apply that added it.
  ///
  /// Only the first apply that handles an event type adds a listener for it.
  final Map<String, ({ApplyParams param, EventBinding binding})> _events = {};

  /// Whether no values or listeners remain.
  bool get isEmpty => _values.isEmpty && _events.isEmpty;

  /// Adds the values and listeners of [param] to [node],
  /// skipping any values that [node] already has.
  void apply(web.Element node, ApplyParams param) {
    final added = AppliedDomValues();
    if (param.id case final value? when node.id.isEmpty) {
      node.id = value;
      added.id = value;
    }
    for (final name in param.classes ?? const <String>[]) {
      if (!node.classList.contains(name)) {
        node.classList.add(name);
        (added.classes ??= []).add(name);
      }
    }
    if (param.styles case final properties?) {
      final style = node.inlineStyle;
      if (style != null) {
        for (final MapEntry(:key, :value) in properties.entries) {
          if (style.getPropertyValue(key).isEmpty) {
            style.setProperty(key, value);
            (added.styles ??= []).add(key);
          }
        }
      }
    }
    if (param.attributes case final attrs?) {
      for (final MapEntry(:key, :value) in attrs.entries) {
        if (!node.hasAttribute(key)) {
          node.setAttribute(key, value);
          (added.attributes ??= []).add(key);
        }
      }
    }
    if (!added.isEmpty) _values.add((param: param, values: added));
    if (param.events case final handlers?) {
      for (final MapEntry(:key, :value) in handlers.entries) {
        _events.putIfAbsent(key, () => (param: param, binding: EventBinding(node, key, value)));
      }
    }
  }

  /// Removes the values and listeners that the applies [from] accepts added to [node],
  /// or all of them if [from] is `null`.
  void removeFrom(web.Element node, [bool Function(ApplyParams)? from]) {
    _values.removeWhere((entry) {
      if (from != null && !from(entry.param)) return false;
      entry.values.removeFrom(node);
      return true;
    });
    _events.removeWhere((_, entry) {
      if (from != null && !from(entry.param)) return false;
      entry.binding.clear();
      return true;
    });
  }

  /// Removes the listeners, but leaves the values in place.
  void clearEvents() {
    for (final entry in _events.values) {
      entry.binding.clear();
    }
    _events.clear();
  }
}

/// The render object of a [SlottedChildView], which holds the DOM nodes the view takes over.
///
/// Its only children are the [ChildSlotRenderObject]s of the view's slots.
class SlottedDomRenderObject extends DomRenderFragment {
  SlottedDomRenderObject._(DomRenderObject parent, {this.firstChildNode, this.lastChildNode}) : super(parent, []);

  factory SlottedDomRenderObject._fromNodes(List<web.Node>? nodes, DomRenderObject parent) {
    final nodesToAdd = nodes ?? [if (parent is HydratableDomRenderObject) ...parent.toHydrate];

    if (nodesToAdd.isEmpty) {
      return SlottedDomRenderObject._(parent)..isAttached = true;
    }

    final firstNode = nodesToAdd.first;
    final lastNode = nodesToAdd.last;
    assert(firstNode.parentNode == lastNode.parentNode, 'All nodes must share the same parent.');
    final object = SlottedDomRenderObject._(parent, firstChildNode: firstNode, lastChildNode: lastNode);
    if (parent is HydratableDomRenderObject) {
      final startIndex = parent.toHydrate.indexOf(firstNode);
      final endIndex = parent.toHydrate.indexOf(lastNode);
      if (startIndex != -1 && endIndex != -1 && startIndex <= endIndex) {
        parent.toHydrate.removeRange(startIndex, endIndex + 1);
      }
    }
    if (_realNodeOf(parent).contains(firstNode)) {
      object.isAttached = true;
    } else {
      for (final node in nodesToAdd) {
        object.node.appendChild(node);
      }
    }
    return object;
  }

  /// The first DOM node the view takes over, or `null` if it takes over none.
  @override
  final web.Node? firstChildNode;

  /// The last DOM node the view takes over, or `null` if it takes over none.
  @override
  final web.Node? lastChildNode;

  /// The top-level DOM nodes this view takes over.
  Iterable<web.Node> get _childNodes sync* {
    for (var node = firstChildNode; node != null; node = node.nextSibling) {
      yield node;
      if (node == lastChildNode) break;
    }
  }

  /// The slots that render into this view's nodes.
  ///
  /// A removed slot is detached from the view, but stays here until
  /// the removed slots unmount or it moves to another view,
  /// since its nodes can hold globally keyed children until then.
  final Set<ChildSlotRenderObject> _slots = {};

  @override
  void attach(covariant RenderObject child, {covariant RenderObject? after}) {
    if (child is ChildSlotRenderObject) {
      assert(
        (isAttached ? _realNodeOf(parent!) : node).contains(child.attachTargetNode),
        'Cannot attach a child that is not already part of the component fragment.',
      );
      child.parent = this;
      _slots.add(child);
      child.finalize();
      return;
    }
    throw UnsupportedError('SlottedDomRenderObject cannot have children attached to them.');
  }

  @override
  void remove(covariant RenderObject child) {
    if (child is ChildSlotRenderObject) {
      child.parent = null;
      return;
    }
    throw UnsupportedError('SlottedDomRenderObject cannot have children removed from them.');
  }

  static web.Node _realNodeOf(DomRenderObject object) {
    if (object is DomRenderFragment) {
      return _realNodeOf(object.parent!);
    }
    return object.node;
  }
}

/// The render object of a [ChildSlot], which renders the slot's child
/// into part of the DOM nodes of a [SlottedChildView].
///
/// Create one in [ChildSlot.createRenderObject],
/// with the view's render object as its parent and
/// an element or range that's already within the view's nodes.
class ChildSlotRenderObject extends DomRenderObject
    with MultiChildDomRenderObject, HydratableDomRenderObject
    implements RenderChildSlot {
  /// Creates a slot that renders its children as the content of [element],
  /// hydrating the nodes already in it.
  ChildSlotRenderObject(SlottedDomRenderObject parent, web.Element element) : this._(parent, element: element);

  /// Creates a slot that renders its children between the sibling nodes [start] and [end],
  /// hydrating the nodes already between them.
  ChildSlotRenderObject.between(SlottedDomRenderObject parent, web.Node start, web.Node end)
    : this._(parent, start: start, end: end);

  /// Creates a slot that renders into [_element] or, when it's `null`,
  /// between [_start] and [_end], hydrating the nodes already there.
  ChildSlotRenderObject._(SlottedDomRenderObject parent, {this._element, this._start, this._end}) {
    this.parent = parent;
    toHydrate.addAll(_contentNodes);
  }

  /// The element whose content this slot renders,
  /// or `null` if it renders between [_start] and [_end].
  final web.Element? _element;

  /// The node after which children are placed,
  /// even if the range is initially empty,
  /// or `null` to place them at the start of [node].
  final web.Node? _start;

  /// The node before which the contents end,
  /// or `null` if they run to the end of [node].
  final web.Node? _end;

  /// The element this slot renders its children into.
  ///
  /// For a slot created with [ChildSlotRenderObject.between], this is the markers' parent element,
  /// or the view's destination element while its top-level markers are in a document fragment.
  @override
  web.Element get node =>
      _element ?? _start!.parentElement ?? SlottedDomRenderObject._realNodeOf(parent!) as web.Element;

  /// The node this slot inserts its children into.
  ///
  /// This is [node], except that a slot created with [ChildSlotRenderObject.between]
  /// inserts into its markers' current parent, which is
  /// the view's document fragment until the view attaches.
  @override
  web.Node get attachTargetNode => _start == null ? node : _start.parentNode!;

  // A keyed slot can move to another view, so check against its current view.
  @internal
  @override
  bool get rendersIntoParent {
    final view = parent;
    return view != null && node == SlottedDomRenderObject._realNodeOf(view);
  }

  /// The current contents, which can differ from the nodes originally hydrated.
  Iterable<web.Node> get _contentNodes => siblingsUntil(_start == null ? node.firstChild : _start.nextSibling, _end);

  final Set<_PreserveContentRenderObject> _preservedContent = {};
  bool _finalizePending = false;

  @override
  void attach(DomRenderObject child, {DomRenderObject? after}) {
    if (child is _PreserveContentRenderObject) {
      _preservedContent.add(child);
      child.parent = this;
      return;
    }
    attachChild(child, after, startNode: _start);
  }

  @override
  void remove(DomRenderObject child) {
    if (child is _PreserveContentRenderObject) {
      _preservedContent.remove(child);
      child.parent = null;
      if (_preservedContent.isEmpty && _finalizePending) {
        ClientAppBinding.ensureInitialized().addPostFrameCallback(() {
          if (parent != null) {
            finalize();
          }
        });
      }
      return;
    }
    removeChild(child);
  }

  @override
  void finalize() {
    // Defer finalization of this slot while it contains a [_PreserveContentRenderObject].
    if (_preservedContent.isNotEmpty) {
      _finalizePending = true;
      return;
    }
    _finalizePending = false;
    super.finalize();
  }
}

/// A placeholder [DomRenderFragment] created by [ChildSlot.preserveContent] that
/// preserves a [ChildSlotRenderObject]'s unhydrated DOM content by deferring
/// its [ChildSlotRenderObject.finalize] while attached.
class _PreserveContentRenderObject extends DomRenderFragment {
  _PreserveContentRenderObject(DomRenderObject parent) : super(parent, const []);
}

class _PreserveContent extends Component {
  const _PreserveContent({super.key});

  @override
  Element createElement() => _PreserveContentElement(this);
}

class _PreserveContentElement extends LeafRenderObjectElement {
  _PreserveContentElement(_PreserveContent super.component);

  @override
  RenderObject createRenderObject() {
    final parent = parentRenderObjectElement!.renderObject;
    assert(
      parent is ChildSlotRenderObject,
      'ChildSlot.preserveContent() must be a direct render child of a ChildSlot.',
    );
    return _PreserveContentRenderObject(parent as DomRenderObject);
  }

  @override
  void updateRenderObject(RenderObject renderObject) {}
}

/// Indexes the roots once and shares ancestor lookups across membership checks.
bool Function(web.Node) _subtreeFilter(Iterable<web.Node> roots) {
  final inside = nodeMap<web.Node, bool>();
  for (final root in roots) {
    inside[root] = true;
  }
  if (inside.isEmpty) return (_) => false;

  bool contains(web.Node node) {
    final known = inside[node];
    if (known != null) return known;
    final parent = node.parentNode;
    return inside[node] = parent != null && contains(parent);
  }

  return contains;
}
