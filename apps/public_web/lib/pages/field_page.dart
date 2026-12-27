import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:messages/messages.dart';

import '../components/available_slots.dart';
import '../components/opening_hours_table.dart';
import '../data/fields.dart';

class FieldPage extends StatelessComponent {
  const FieldPage({required this.info, super.key});

  final FieldInfo info;

  @override
  Component build(BuildContext context) {
    final FieldInfo(:field, :schedules) = info;
    final price = '${formatPrice(field.pricePerHour)} po satu';
    return .fragment([
      Document.head(
        meta: {
          'description':
              '${field.name}: ${sportLabel(field.sport)}, ${field.city}, ${field.address}. Cena: $price. Radno vreme i kontakt.',
        },
      ),
      p([
        a(href: '/tereni', [.text('Svi tereni')]),
      ]),
      h1([.text(field.name)]),
      if (field.imageUrls.isNotEmpty)
        div(classes: 'photos', [
          for (final (index, url) in field.imageUrls.indexed)
            img(
              src: url,
              alt: field.imageUrls.length == 1
                  ? '${field.name}, slika terena'
                  : '${field.name}, slika ${index + 1} od ${field.imageUrls.length}',
            ),
        ]),
      if (field.description.isNotEmpty) p([.text(field.description)]),
      dl(classes: 'details', [
        dt([.text('Sport')]),
        dd([.text(sportLabel(field.sport))]),
        dt([.text('Adresa')]),
        dd([.text('${field.address}, ${field.city}')]),
        dt([.text('Cena')]),
        dd(classes: 'price', [.text(price)]),
        dt([.text('Telefon')]),
        dd([
          a(href: 'tel:${field.contactPhone.replaceAll(RegExp(r'[^0-9+]'), '')}', [.text(field.contactPhone)]),
        ]),
      ]),
      section([
        h2([.text('Radno vreme')]),
        OpeningHoursTable(schedules: schedules),
      ]),
      section([
        h2([.text('Slobodni termini')]),
        AvailableSlots(fieldId: field.id.value),
        p([.text('Termin se rezerviše u aplikaciji Terenzo.')]),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.photos', [
      css('&').styles(
        display: .grid,
        gap: Gap.all(const Unit.variable('--space-s')),
        raw: {'grid-template-columns': 'repeat(auto-fit, minmax(min(16rem, 100%), 1fr))'},
      ),
      css('img').styles(
        width: 100.percent,
        raw: {'aspect-ratio': '16 / 9', 'object-fit': 'cover', 'border-radius': 'var(--corner-large)'},
      ),
    ]),
    css('.details', [
      css('dt').styles(color: const Color.variable('--color-on-surface-variant')),
      css('dd').styles(margin: .only(left: .zero, bottom: const Unit.variable('--space-m'))),
    ]),
  ];
}
