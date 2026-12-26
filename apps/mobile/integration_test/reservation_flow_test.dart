import 'package:domain/domain.dart' show SlotState;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:messages/messages.dart';
import 'package:mobile/data/mobile_auth.dart';
import 'package:mobile/data/mobile_availability_repository.dart';
import 'package:mobile/data/mobile_demo_data.dart';
import 'package:mobile/data/mobile_field_repository.dart';
import 'package:mobile/data/mobile_repository.dart';
import 'package:mobile/data/mobile_schedule_repository.dart';
import 'package:mobile/main.dart';
import 'package:mobile/text/field_texts.dart';

/// Glavni tok: posetilac bira teren i termin, prijavi se, rezerviše i vidi rezervaciju „Na čekanju“.
///
/// Podaci su lažni (odluka 10), sa kašnjenjem kao na mreži. Test posle svakog koraka čeka ishod na ekranu, a
/// rezerviše prekosutra, pa prolazi u svako doba dana.
const _delay = Duration(milliseconds: 300);

/// Crta ekran dok se [finder] ne pojavi, najduže [timeout].
Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(deadline)) {
      throw TestFailure('$finder se nije pojavio za $timeout.');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Čeka da se [finder] pojavi, dovede ga na ekran i dodirne.
Future<void> tapWhenReady(WidgetTester tester, Finder finder) async {
  await waitFor(tester, finder);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('posetilac rezerviše termin i vidi ga na čekanju', (
    tester,
  ) async {
    final reservations = createMobileRepository(delay: _delay);
    final user = MobileDemoData.accounts.first.user;
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day + 2);

    await tester.pumpWidget(
      MyApp(
        repository: reservations,
        availabilityRepository: createMobileAvailabilityRepository(
          reservations: reservations,
          delay: _delay,
        ),
        fieldRepository: createMobileFieldRepository(delay: _delay),
        scheduleRepository: createMobileScheduleRepository(),
        authRepository: createMobileAuthRepository(delay: _delay),
      ),
    );

    // Početni ekran, pa spisak terena, pa teren.
    await tapWhenReady(tester, find.text('Pregledaj terene'));
    await tapWhenReady(tester, find.text('Arena Fudbal'));

    // Dan: prekosutra, koji može da bude i u sledećem mesecu.
    await waitFor(tester, find.text('O terenu'));
    await tester.scrollUntilVisible(
      find.textContaining('Datum: '),
      200,
      scrollable: find
          .ancestor(
            of: find.text('O terenu'),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tapWhenReady(tester, find.textContaining('Datum: '));
    if (day.month != now.month) {
      await tapWhenReady(tester, find.byTooltip('Next month'));
    }
    await tapWhenReady(
      tester,
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.text('${day.day}'),
      ),
    );
    await tapWhenReady(tester, find.text('OK'));
    await waitFor(tester, find.text('Datum: ${formatDate(day)}'));

    // Prvi slobodan termin tog dana.
    final slot = find
        .widgetWithText(ListTile, slotStateLabel(SlotState.free))
        .first;
    await waitFor(tester, slot);
    final time = tester
        .widget<Text>(
          find.descendant(of: slot, matching: find.byType(Text)).first,
        )
        .data!;
    await tapWhenReady(tester, slot);

    // Rezervisanje traži prijavu, a posle nje se vraća na isti termin.
    await waitFor(tester, find.text('Prijavite se da biste rezervisali teren'));
    await tester.enterText(find.byType(TextField).at(0), user.email);
    await tester.enterText(
      find.byType(TextField).at(1),
      MobileDemoData.demoPassword,
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapWhenReady(tester, find.widgetWithText(FilledButton, 'Prijavi se'));

    await waitFor(tester, find.text('Nova rezervacija'));
    await tester.scrollUntilVisible(
      find.text('Potvrdi rezervaciju'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tapWhenReady(tester, find.text('Potvrdi rezervaciju'));
    await waitFor(tester, find.text('Rezervacija je uspešno kreirana!'));

    // Nazad na terenu taj termin više nije slobodan.
    await waitFor(tester, find.text('Detalji terena'));
    final booked = find.ancestor(
      of: find.text(time),
      matching: find.byType(ListTile),
    );
    await waitFor(tester, booked);
    expect(
      find.descendant(
        of: booked,
        matching: find.text(slotStateLabel(SlotState.free)),
      ),
      findsNothing,
    );

    // Ishod: baš ta rezervacija je među mojima i čeka potvrdu vlasnika.
    await tapWhenReady(tester, find.text('Rezervacije'));
    final mine = find.ancestor(
      of: find.text(formatDate(day)),
      matching: find.byType(Card),
    );
    await waitFor(tester, find.text('Moje rezervacije'));
    await waitFor(tester, find.byType(Card));
    await tester.scrollUntilVisible(
      mine,
      200,
      scrollable: find
          .ancestor(
            of: find.byType(Card).first,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    for (final text in ['Arena Fudbal', time, 'Na čekanju']) {
      expect(
        find.descendant(of: mine, matching: find.text(text)),
        findsOneWidget,
      );
    }
  });
}
