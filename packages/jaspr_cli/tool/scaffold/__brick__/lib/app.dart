import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';{{#routing}}
import 'package:jaspr_router/jaspr_router.dart';{{/routing}}
{{#routing}}
import 'components/header.dart';{{/routing}}
import 'pages/about.dart';
import 'pages/home.dart';

// The main component of your application.{{#server}}
//{{#multipage}}
// By using multi-page routing, this component will only be built on the server during pre-rendering and
// **not** executed on the client. Instead, only components annotated with `@client` (like [Home])
// will be compiled and mounted on the client.
class App extends StatelessComponent {
  const App({super.key});{{/multipage}}{{^multipage}}
// By using the @client annotation this component will be automatically compiled to JavaScript and mounted
// on the client. Therefore:
// - this file and any imported file must be compilable for both server and client environments.
// - this component and any child components will be built once on the server during pre-rendering and then
//   again on the client during normal rendering.
@client
class App extends StatefulComponent {
  const App({super.key});

  @override
  State<App> createState() => AppState();
}

class AppState extends State<App> {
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
  }{{/multipage}}{{/server}}{{^server}}
class App extends StatelessComponent {
  const App({super.key});{{/server}}

  @override
  Component build(BuildContext context) {
    // This method is rerun every time the component is rebuilt.

    // Renders a <div class="main"> HTML element with children.
    return div(classes: 'main', [{{#routing}}{{#multipage}}
      const Header(),
      // `main_` renders the HTML `<main>` landmark (suffixed to avoid colliding with Dart's `main()`).
      main_([
        Router(routes: [
          Route(path: '/', title: 'Home', builder: (context, state) => const Home()),
          Route(path: '/about', title: 'About', builder: (context, state) => const About()),
        ]),
      ]),{{/multipage}}{{^multipage}}
      Router(routes: [
        ShellRoute(
          builder: (context, state, child) => .fragment([
            const Header(),
            // `main_` renders the HTML `<main>` landmark (suffixed to avoid colliding with Dart's `main()`).
            main_([child]),
          ]),
          routes: [
            Route(path: '/', title: 'Home', builder: (context, state) => const Home()),
            Route(path: '/about', title: 'About', builder: (context, state) => const About()),
          ],
        ),
      ]),{{/multipage}}{{/routing}}{{^routing}}
      // `main_` renders the HTML `<main>` landmark (suffixed to avoid colliding with Dart's `main()`).
      main_([
        const Home(),
        const About(),
      ]),{{/routing}}
    ]);
  }

  // Defines the CSS styles for this component.
  //
  // By using the @css annotation, these will be rendered automatically to CSS and included in your page.
  // Must be a variable or getter of type [List<StyleRule>].
  @css
  static List<StyleRule> get styles => [
    css('.main', [
      // The '&' refers to the parent selector of a nested style rule.
      css('&').styles(
        display: .flex,
        minHeight: 100.vh,
        flexDirection: .column,
        raw: {
          'min-height': '100dvh',
          // `raw` lets us use CSS gradients that are not yet typed on `Styles.backgroundImage`.
          'background-image': 'radial-gradient(ellipse 75% 40% at 50% -10%, rgba(0, 102, 180, 0.08), transparent)',
        },
      ),
      css('main').styles(
        display: .flex,
        padding: .symmetric(vertical: {{#routing}}3.rem{{/routing}}{{^routing}}4.rem{{/routing}}, horizontal: 1.5.rem),
        flexDirection: .column,
        justifyContent: .center,
        alignItems: .center,{{^routing}}
        gap: .all(4.rem),{{/routing}}
        flex: .grow(1),
      ),
    ]),
  ];
}
