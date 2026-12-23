import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

@client
class CaseStudyPagesStack extends StatefulComponent {
  const CaseStudyPagesStack({required this.child, super.key});

  final Component child;

  @override
  State createState() => _CaseStudyPagesStackState();
}

class _CaseStudyPagesStackState extends State<CaseStudyPagesStack> {
  final _stackKey = GlobalNodeKey<web.HTMLDivElement>();
  web.IntersectionObserver? _observer;
  bool _inView = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) return;

    context.binding.addPostFrameCallback(() {
      final node = _stackKey.currentNode;
      if (!mounted || node == null) return;

      _observer = web.IntersectionObserver(
        ((JSArray<web.IntersectionObserverEntry> entries) {
          final entry = entries.toDart.firstOrNull;
          if (entry == null || !mounted) return;
          final intersecting = entry.isIntersecting;
          if (intersecting != _inView) {
            setState(() {
              _inView = intersecting;
            });
          }
        }).toJS,
        web.IntersectionObserverInit(threshold: 0.35.toJS),
      )..observe(node);
    });
  }

  @override
  void dispose() {
    _observer?.disconnect();
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    return div(
      key: _stackKey,
      classes: 'pages-stack${_inView ? ' in-view' : ''}',
      [component.child],
    );
  }
}
