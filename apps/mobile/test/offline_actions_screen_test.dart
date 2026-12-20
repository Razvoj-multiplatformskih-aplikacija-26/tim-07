import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/data/mobile_auth.dart';
import 'package:mobile/data/mobile_availability_repository.dart';
import 'package:mobile/data/mobile_demo_data.dart';
import 'package:mobile/data/mobile_field_repository.dart';
import 'package:mobile/data/mobile_repository.dart';
import 'package:mobile/data/mobile_schedule_repository.dart';
import 'package:mobile/data/offline_services.dart';
import 'package:mobile/main.dart';

final class _NoConnection implements OperationSender {
  final sent = <(OfflineOperation, String)>[];

  @override
  Future<SendOutcome> send(
    OfflineOperation operation, {
    required String idempotencyKey,
  }) async {
    sent.add((operation, idempotencyKey));
    return const TryLater('nema veze');
  }
}

final _user = MobileDemoData.accounts[0].user;

void main() {
  late _NoConnection sender;

  Future<void> pumpApp(
    WidgetTester tester, {
    required String location,
    int? ratedReservation,
  }) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    sender = _NoConnection();
    final reservations = createMobileRepository(delay: Duration.zero);
    final fieldRepository = createMobileFieldRepository(delay: Duration.zero);
    late final OfflineServices offline;
    offline = OfflineServices(
      fields: InMemoryFieldsFeed(
        load: fieldRepository.getPublicFields,
        loadOne: fieldRepository.getFieldById,
      ),
      reservations: InMemoryMyReservationsFeed(
        load: () async => [
          for (final reservation in await reservations.getReservationsByUser(
            _user.id,
          ))
            if (reservation.id.value == ratedReservation)
              reservation.copyWith(fieldRating: 4)
            else
              reservation,
        ],
      ),
      favorites: InMemoryFavoritesFeed(load: () async => const {}),
      queue: InMemoryOperationQueue(
        sender: sender,
        currentUser: () => offline.user,
      ),
    );
    final auth = createMobileAuthRepository(delay: Duration.zero);
    await auth.logIn(email: _user.email, password: MobileDemoData.demoPassword);

    await tester.pumpWidget(
      MyApp(
        repository: reservations,
        availabilityRepository: createMobileAvailabilityRepository(
          reservations: reservations,
          delay: Duration.zero,
        ),
        fieldRepository: fieldRepository,
        scheduleRepository: createMobileScheduleRepository(),
        authRepository: auth,
        initialLocation: location,
        offline: offline,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'srce dodaje teren u omiljene bez mreže, odmah, uz oznaku da čeka slanje',
    (tester) async {
      await pumpApp(tester, location: '/fields/1');
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);

      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(find.byIcon(Icons.schedule), findsOneWidget);
      expect(sender.sent.single.$1, const AddFavorite(FieldId(1)));
      expect(sender.sent.single.$2, isNotEmpty);
    },
  );

  testWidgets(
    'ekran omiljenih pokazuje omiljeni teren i oznaku „Čeka slanje“',
    (tester) async {
      await pumpApp(tester, location: '/fields/1');
      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pumpAndSettle();

      GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/favorites');
      await tester.pumpAndSettle();

      expect(find.text('Omiljeni tereni'), findsOneWidget);
      expect(find.text('Arena Fudbal'), findsOneWidget);
      expect(find.text('Čeka slanje.'), findsOneWidget);
    },
  );

  testWidgets('završena rezervacija se ocenjuje bez mreže; ocena čeka slanje', (
    tester,
  ) async {
    await pumpApp(tester, location: '/reservations/6');

    await tester.tap(find.text('Oceni teren'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ocena 4'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Oceni'));
    await tester.pumpAndSettle();

    expect(find.text('Ocena čeka slanje.'), findsOneWidget);
    expect(
      sender.sent.single.$1,
      const RateField(reservationId: ReservationId(6), rating: 4),
    );
  });

  testWidgets('ocenjena rezervacija pokazuje dodeljenu ocenu, bez dugmeta za ocenu', (
    tester,
  ) async {
    await pumpApp(tester, location: '/reservations/6', ratedReservation: 6);

    expect(find.text('Oceni teren'), findsNothing);
    expect(find.text('Tvoja ocena terena'), findsOneWidget);
    expect(find.text('4/5'), findsOneWidget);
  });

  testWidgets('rezervacija koja nije završena se ne nudi za ocenu', (
    tester,
  ) async {
    await pumpApp(tester, location: '/reservations/1');

    expect(find.text('Oceni teren'), findsNothing);
  });

  testWidgets(
    'otkazivanje bez mreže: rezervacija se odmah prikazuje kao otkazana uz „Čeka slanje“',
    (tester) async {
      await pumpApp(tester, location: '/reservations/1');
      expect(find.text('Otkaži rezervaciju'), findsOneWidget);

      await tester.tap(find.text('Otkaži rezervaciju'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Da, otkaži'));
      await tester.pumpAndSettle();

      expect(find.text('Čeka slanje.'), findsOneWidget);
      expect(find.text('Otkaži rezervaciju'), findsNothing);
      expect(
        sender.sent.single.$1,
        isA<CancelOwnReservation>().having(
          (operation) => operation.reservationId,
          'rezervacija',
          const ReservationId(1),
        ),
      );
    },
  );
}
