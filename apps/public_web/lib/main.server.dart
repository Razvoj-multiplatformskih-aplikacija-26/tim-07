import 'dart:io';

import 'package:design_tokens/design_tokens.dart' as tokens;
import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';

import 'app.dart';
import 'data/fields.dart';
import 'main.server.options.dart';
import 'styles/brand.dart';

Future<void> main() async {
  final List<FieldInfo> fields;
  try {
    fields = await loadFields();
  } catch (error) {
    stderr.writeln('Podaci o terenima nisu učitani sa $serverUrl: $error');
    exit(1);
  }
  Jaspr.initializeApp(options: defaultServerOptions);
  runApp(
    Document(
      lang: 'sr-Latn',
      title: 'Terenzo',
      meta: {'theme-color': cssColor(tokens.ColorTokens.light.primary)},
      head: [link(rel: 'icon', href: '/favicon.png', type: 'image/png')],
      styles: brandStyles,
      body: App(fields: fields),
    ),
  );
}
