import 'dart:convert';

import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:jaspr/server.dart';
import 'package:messages/messages.dart';
import 'package:public_web/components/available_slots.dart';
import 'package:public_web/main.server.options.dart';
import 'package:test/test.dart';

// Četvrtak 31. 12. 2026.
final today = DateTime(2026, 12, 31);

AvailabilitySlot slot(int hour, SlotState state) => AvailabilitySlot(
  startTime: DateTime(2026, 12, 31, hour),
  endTime: DateTime(2026, 12, 31, hour + 1),
  state: state,
);

Future<String> html(Component component) async =>
    utf8.decode((await renderComponent(Document(lang: 'sr-Latn', body: component))).body);

Future<String> picker(AvailabilityState state) =>
    html(SlotPicker(state: state, today: today, onDaySelected: (_) {}, onRetry: () {}));

void main() {
  setUpAll(() => Jaspr.initializeApp(options: defaultServerOptions));

  test('the built page only says that slots load in the browser', () async {
    final page = await html(const AvailableSlots(fieldId: 1));

    expect(page, contains('Slobodni termini se učitavaju u pregledaču.'));
    expect(page, isNot(contains('<button')));
  });

  test('seven days are buttons, also over the new year, and the chosen one is marked', () async {
    final page = await picker(AvailabilityLoading(day: DateTime(2027, 1, 1)));

    expect('aria-pressed="'.allMatches(page), hasLength(7));
    expect('aria-pressed="true"'.allMatches(page), hasLength(1));
    expect(page, matches(RegExp('aria-pressed="true"[^>]*>Petak 1.1.<')));
    expect(page, contains('>Danas<'));
    expect(page, contains('Učitavanje termina…'));
  });

  test('free and taken slots have their time, label and count', () async {
    final page = await picker(
      AvailabilityLoaded(slots: [slot(8, SlotState.free), slot(9, SlotState.taken)], day: today),
    );

    expect(page, allOf(contains('08:00 - 09:00'), contains('Slobodan termin'), contains('Zauzet termin')));
    expect(page, contains('Slobodnih termina: 1 od 2'));
  });

  test('a closed day says so and has nothing to retry', () async {
    final page = await picker(AvailabilityEmpty(day: today));

    expect(page, contains(fieldClosedMessage));
    expect(page, isNot(contains('Pokušaj ponovo')));
  });

  test('without the server and for a removed field there is a message and a retry', () async {
    final offline = await picker(AvailabilityNeedsConnection(day: today));
    final removed = await picker(AvailabilityError(fieldNotAvailableMessage, day: today));

    expect(offline, allOf(contains('Nema veze sa serverom.'), contains('Pokušaj ponovo')));
    expect(removed, allOf(contains('Ovaj teren više nije dostupan.'), contains('Pokušaj ponovo')));
  });
}
