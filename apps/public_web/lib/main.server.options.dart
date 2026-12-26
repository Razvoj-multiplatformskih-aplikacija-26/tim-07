// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/server.dart';
import 'package:public_web/components/opening_hours_table.dart'
    as _opening_hours_table;
import 'package:public_web/components/site_header.dart' as _site_header;
import 'package:public_web/pages/field_page.dart' as _field_page;
import 'package:public_web/pages/fields_page.dart' as _fields_page;
import 'package:public_web/pages/home_page.dart' as _home_page;
import 'package:public_web/pages/privacy_page.dart' as _privacy_page;
import 'package:public_web/app.dart' as _app;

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
  styles: () => [
    ..._app.App.styles,
    ..._opening_hours_table.OpeningHoursTable.styles,
    ..._site_header.SiteHeader.styles,
    ..._field_page.FieldPage.styles,
    ..._fields_page.FieldsPage.styles,
    ..._home_page.HomePage.styles,
    ..._privacy_page.PrivacyPage.styles,
  ],
);
