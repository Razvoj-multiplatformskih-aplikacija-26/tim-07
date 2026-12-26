import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messages/messages.dart';
import 'package:mobile/data/mobile_auth.dart';
import 'package:mobile/data/mobile_availability_repository.dart';
import 'package:mobile/data/mobile_demo_data.dart';
import 'package:mobile/data/mobile_field_repository.dart';
import 'package:mobile/data/mobile_repository.dart';
import 'package:mobile/data/mobile_schedule_repository.dart';
import 'package:mobile/main.dart';

final _user = MobileDemoData.accounts[0].user;

void main() {
  late FakeAuthRepository auth;

  Future<void> openScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    auth = createMobileAuthRepository(delay: Duration.zero);
    await auth.logIn(email: _user.email, password: MobileDemoData.demoPassword);
    final reservations = createMobileRepository(delay: Duration.zero);
    await tester.pumpWidget(
      MyApp(
        repository: reservations,
        availabilityRepository: createMobileAvailabilityRepository(
          reservations: reservations,
          delay: Duration.zero,
        ),
        fieldRepository: createMobileFieldRepository(delay: Duration.zero),
        scheduleRepository: createMobileScheduleRepository(),
        authRepository: auth,
        initialLocation: '/fields',
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Nalog').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Obriši nalog'));
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester, String password) async {
    await tester.enterText(find.byType(TextField), password);
    await tester.tap(find.text('Obriši nalog'));
    await tester.pumpAndSettle();
  }

  AppUser? signedIn(WidgetTester tester) =>
      tester.element(find.byType(Scaffold).first).read<AuthBloc>().state.user;

  testWidgets('posle lozinke i potvrde nalog je obrisan, a korisnik odjavljen', (
    tester,
  ) async {
    await openScreen(tester);
    expect(find.text('Šta se briše'), findsOneWidget);

    await submit(tester, MobileDemoData.demoPassword);
    expect(find.text('Obrisati nalog?'), findsOneWidget);
    await tester.tap(find.text('Obriši trajno'));
    await tester.pumpAndSettle();

    expect(find.text(accountDeletedMessage), findsOneWidget);
    expect(signedIn(tester), isNull);
    expect(auth.stored, isNull);
  });

  testWidgets('bez potvrde se ništa ne briše', (tester) async {
    await openScreen(tester);

    await submit(tester, MobileDemoData.demoPassword);
    await tester.tap(find.text('Odustani'));
    await tester.pumpAndSettle();

    expect(signedIn(tester), _user);
    expect(auth.stored, isNotNull);
  });

  testWidgets('pogrešna lozinka i rad bez mreže ostavljaju nalog, uz poruku', (
    tester,
  ) async {
    await openScreen(tester);

    await submit(tester, 'pogrešna');
    await tester.tap(find.text('Obriši trajno'));
    await tester.pumpAndSettle();
    expect(find.text(deletionWrongPasswordMessage), findsOneWidget);

    auth.simulateUnreachable = true;
    await submit(tester, MobileDemoData.demoPassword);
    await tester.tap(find.text('Obriši trajno'));
    await tester.pumpAndSettle();
    expect(find.text(deletionNeedsConnectionMessage), findsOneWidget);
    expect(signedIn(tester), _user);
  });
}
