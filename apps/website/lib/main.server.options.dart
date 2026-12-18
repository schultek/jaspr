// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/server.dart';
import 'package:website/components/layout/header.dart' as _header;
import 'package:website/components/case_study_pages_stack.dart'
    as _case_study_pages_stack;
import 'package:website/pages/consulting/components/consulting_inquiry.dart'
    as _consulting_inquiry;
import 'package:website/pages/home/0_hero/components/install_command.dart'
    as _install_command;
import 'package:website/pages/home/0_hero/components/meet_jaspr_button.dart'
    as _meet_jaspr_button;
import 'package:website/pages/home/2_meet/components/modes_animation.dart'
    as _modes_animation;
import 'package:website/pages/home/3_devex/components/counter_button.dart'
    as _counter_button;
import 'package:website/pages/home/8_community/components/sponsors_list.dart'
    as _sponsors_list;
import 'package:website/pages/showcase/showcase_gallery.dart'
    as _showcase_gallery;

/// Default [ServerOptions] for use with your Jaspr project.
///
/// Use this to initialize Jaspr **before** calling [runApp].
///
/// Example:
/// ```dart
/// import 'main.server.options.dart';
///
/// void main() {
///   Jaspr.initializeApp(
///     options: defaultServerOptions,
///   );
///
///   runApp(...);
/// }
/// ```
ServerOptions get defaultServerOptions => ServerOptions(
  clientId: 'main.client.dart.js',
  clients: {
    _case_study_pages_stack.CaseStudyPagesStack:
        ClientTarget<_case_study_pages_stack.CaseStudyPagesStack>(
          'case_study_pages_stack',
          params: __case_study_pages_stackCaseStudyPagesStack,
        ),
    _header.Header: ClientTarget<_header.Header>(
      'header',
      params: __headerHeader,
    ),
    _consulting_inquiry.ConsultingInquiry:
        ClientTarget<_consulting_inquiry.ConsultingInquiry>(
          'consulting_inquiry',
        ),
    _install_command.InstallCommand:
        ClientTarget<_install_command.InstallCommand>(
          'install_command',
          params: __install_commandInstallCommand,
        ),
    _meet_jaspr_button.MeetJasprButton:
        ClientTarget<_meet_jaspr_button.MeetJasprButton>('meet_jaspr_button'),
    _modes_animation.ModesAnimation:
        ClientTarget<_modes_animation.ModesAnimation>('modes_animation'),
    _counter_button.CounterButton: ClientTarget<_counter_button.CounterButton>(
      'counter_button',
    ),
    _sponsors_list.SponsorsList: ClientTarget<_sponsors_list.SponsorsList>(
      'sponsors_list',
    ),
    _showcase_gallery.ShowcaseGallery:
        ClientTarget<_showcase_gallery.ShowcaseGallery>(
          'showcase_gallery',
          params: __showcase_galleryShowcaseGallery,
        ),
  },
  stylesId: 'main.css',
);

Map<String, Object?> __case_study_pages_stackCaseStudyPagesStack(
  _case_study_pages_stack.CaseStudyPagesStack c,
) => {'child': c.child};
Map<String, Object?> __headerHeader(_header.Header c) => {
  'showHome': c.showHome,
};
Map<String, Object?> __install_commandInstallCommand(
  _install_command.InstallCommand c,
) => {'command': c.command};
Map<String, Object?> __showcase_galleryShowcaseGallery(
  _showcase_gallery.ShowcaseGallery c,
) => {'items': c.items};
