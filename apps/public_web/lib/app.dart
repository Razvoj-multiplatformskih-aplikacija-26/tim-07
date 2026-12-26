import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_router/jaspr_router.dart';

import 'components/site_header.dart';
import 'data/fields.dart';
import 'pages/field_page.dart';
import 'pages/fields_page.dart';
import 'pages/home_page.dart';
import 'pages/not_found_page.dart';

class App extends StatelessComponent {
  const App({required this.fields, super.key});

  final List<FieldInfo> fields;

  @override
  Component build(BuildContext context) => .fragment([
    const SiteHeader(),
    main_([
      Router(
        routes: [
          Route(path: '/', title: 'Terenzo', builder: (context, state) => const HomePage()),
          Route(
            path: '/tereni',
            title: 'Tereni · Terenzo',
            builder: (context, state) => FieldsPage(fields: fields),
          ),
          for (final info in fields)
            Route(
              path: fieldPath(info.field.id),
              title: '${info.field.name} · Terenzo',
              builder: (context, state) => FieldPage(info: info),
            ),
          Route(
            path: '/404',
            title: 'Nije pronađeno · Terenzo',
            builder: (context, state) => const NotFoundPage(),
          ),
        ],
      ),
    ]),
    footer(classes: 'site-footer', [
      p([.text('Terenzo je projekat sa predmeta Razvoj multiplatformskih aplikacija na RAF-u.')]),
    ]),
  ]);

  @css
  static List<StyleRule> get styles => [
    css('.site-footer').styles(
      padding: .all(const Unit.variable('--space-l')),
      margin: .only(top: const Unit.variable('--space-xxl')),
      textAlign: .center,
      color: const Color.variable('--color-on-surface-variant'),
      raw: {'font-size': 'var(--text-small)'},
    ),
  ];
}
