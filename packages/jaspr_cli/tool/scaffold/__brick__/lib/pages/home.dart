import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/counter.dart';
import '../constants/theme.dart';
{{#multipage}}
// By using the @client annotation this component will be automatically compiled to JavaScript and mounted
// on the client. Therefore:
// - this file and any imported file must be compilable for both server and client environments.
// - this component and any child components will be built once on the server during pre-rendering and then
//   again on the client during normal rendering.
@client
class Home extends StatefulComponent {
  const Home({super.key});

  @override
  State<Home> createState() => HomeState();
}

class HomeState extends State<Home> {
  @override
  void initState() {
    super.initState();
    // Run code depending on the rendering environment.
    if (kIsWeb) {
      print('Hello client');
      // In server/static mode, `main.client.dart` mounts `ClientApp()`, so per-component
      // client initialization logic belongs here inside `initState()` guarded by `kIsWeb`.
    } else {
      print('Hello server');
    }
  }{{/multipage}}{{^multipage}}
class Home extends StatelessComponent {
  const Home({super.key});{{/multipage}}

  @override
  Component build(BuildContext context) {
    return const section(classes: 'hero', [
      div(classes: 'logo-wrap', [
        // Assets in `web/` are served from the root path; explicit dimensions prevent layout shift.
        img(src: 'images/logo.svg', alt: 'Jaspr logo', width: 76, height: 99),
      ]),
      h1([.text('Welcome')]),
      p(classes: 'subtitle', [.text('You successfully created a new Jaspr site.')]),
      div(classes: 'counter-wrap', [
        Counter(),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.hero', [
      css('&').styles(
        display: .flex,
        flexDirection: .column,
        alignItems: .center,
        gap: .all(1.rem),
        textAlign: .center,
      ),
      css('.logo-wrap').styles(
        display: .flex,
        padding: .all(1.25.rem),
        margin: .only(bottom: 0.5.rem),
        border: .all(color: borderColor, width: 2.px),
        radius: .circular(20.px),
        shadow: cardShadow,
        justifyContent: .center,
        alignItems: .center,
        raw: cardBackground,
      ),
      css('.subtitle').styles(
        fontSize: 1.1.rem,
      ),
      css('.counter-wrap').styles(
        margin: .only(top: 1.5.rem),
      ),
    ]),
  ];
}
