import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:messages/messages.dart';

import '../data/fields.dart';

class FieldsPage extends StatelessComponent {
  const FieldsPage({required this.fields, super.key});

  final List<FieldInfo> fields;

  @override
  Component build(BuildContext context) => .fragment([
    const Document.head(meta: {'description': 'Svi sportski tereni na Terenzu: sport, grad, adresa i cena po satu.'}),
    h1([.text('Tereni')]),
    if (fields.isEmpty)
      p([.text('Trenutno nema dostupnih terena.')])
    else
      ul(classes: 'fields', [
        for (final FieldInfo(:field) in fields)
          li([
            h2([
              a(href: fieldPath(field.id), [.text(field.name)]),
            ]),
            p([.text('${sportLabel(field.sport)} · ${field.city}, ${field.address}')]),
            p(classes: 'price', [.text('${formatPrice(field.pricePerHour)} po satu')]),
          ]),
      ]),
  ]);

  @css
  static List<StyleRule> get styles => [
    css('.fields', [
      css('&').styles(
        display: .grid,
        padding: .zero,
        gap: Gap.all(const Unit.variable('--space-l')),
        raw: {'list-style': 'none', 'grid-template-columns': 'repeat(auto-fill, minmax(min(18rem, 100%), 1fr))'},
      ),
      css('li').styles(
        padding: .all(const Unit.variable('--space-l')),
        backgroundColor: const Color.variable('--color-surface-container'),
        raw: {'border-radius': 'var(--corner-large)', 'overflow-wrap': 'anywhere'},
      ),
      css('& h2, & p').styles(margin: .only(top: .zero, bottom: const Unit.variable('--space-s'))),
    ]),
    css('.price').styles(fontWeight: .w700),
  ];
}
