import 'package:blocs/blocs.dart';
import 'package:contract/contract.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messages/messages.dart';
import 'package:mobile/data/mobile_auth.dart';
import 'package:mobile/data/mobile_availability_repository.dart';
import 'package:mobile/data/mobile_demo_data.dart';
import 'package:mobile/data/mobile_field_repository.dart';
import 'package:mobile/data/mobile_repository.dart';
import 'package:mobile/data/mobile_schedule_repository.dart';
import 'package:mobile/data/offline_services.dart';
import 'package:mobile/main.dart';

final class _Refusing implements OperationSender {
  var sent = 0;

  @override
  Future<SendOutcome> send(
    OfflineOperation operation, {
    required String idempotencyKey,
  }) async {
    sent++;
    return const RefusedByServer(
      ServerRejectedException(ErrorDto(code: ErrorCodes.notFound)),
    );
  }
}

final _user = MobileDemoData.accounts[0].user;

void main() {
  late _Refusing sender;
  late OfflineServices offline;

  Future<void> pumpApp(WidgetTester tester, {required String location}) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    sender = _Refusing();
    final reservations = createMobileRepository(delay: Duration.zero);
    final fieldRepository = createMobileFieldRepository(delay: Duration.zero);
    offline = OfflineServices(
      fields: InMemoryFieldsFeed(
        load: fieldRepository.getPublicFields,
        loadOne: fieldRepository.getFieldById,
      ),
      reservations: InMemoryMyReservationsFeed(
        load: () => reservations.getReservationsByUser(_user.id),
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
    'odbijena izmena: obaveštenje, razlog na spisku, potvrda uklanja odbijanje',
    (tester) async {
      await pumpApp(tester, location: '/fields/1');
      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pumpAndSettle();

      // Odbijena izmena ne ostaje u omiljenima; red je ne šalje ponovo.
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      expect(sender.sent, 1);
      expect(find.text(notAppliedMessage(1)), findsOneWidget);

      await tester.tap(find.text(notAppliedMessage(1)));
      await tester.pumpAndSettle();

      expect(find.text('Dodavanje u omiljene'), findsOneWidget);
      expect(
        find.text(
          'Server je odbio: ${errorMessage(const ErrorDto(code: ErrorCodes.notFound))}',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Potvrdi'));
      await tester.pumpAndSettle();

      expect(find.text(noRejectedChangesMessage), findsOneWidget);
      expect(sender.sent, 1);
    },
  );
}
