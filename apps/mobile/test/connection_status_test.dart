import 'dart:async';

import 'package:blocs/blocs.dart';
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
import 'package:mobile/widgets/sync_status.dart';

final class _Sender implements OperationSender {
  var reachable = false;
  final sent = <OfflineOperation>[];

  @override
  Future<SendOutcome> send(
    OfflineOperation operation, {
    required String idempotencyKey,
  }) async {
    sent.add(operation);
    return reachable ? const Delivered() : const TryLater('nema veze');
  }
}

final _user = MobileDemoData.accounts[0].user;
final _refreshedAt = DateTime(2026, 12, 6, 9, 30);

void main() {
  late _Sender sender;
  late StreamController<bool> reachability;
  late OfflineServices offline;

  Future<void> pumpApp(WidgetTester tester, {required String location}) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    sender = _Sender();
    reachability = StreamController<bool>.broadcast(sync: true);
    addTearDown(reachability.close);
    final reservations = createMobileRepository(delay: Duration.zero);
    final fieldRepository = createMobileFieldRepository(delay: Duration.zero);
    offline = OfflineServices(
      fields: InMemoryFieldsFeed(
        load: fieldRepository.getPublicFields,
        loadOne: fieldRepository.getFieldById,
        clock: () => _refreshedAt,
      ),
      reservations: InMemoryMyReservationsFeed(
        load: () => reservations.getReservationsByUser(_user.id),
        clock: () => _refreshedAt,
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
        connection: ConnectionCubit(
          reachability: reachability.stream,
          probe: () async => false,
          recheck: const Duration(hours: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lista terena pokazuje vezu i vreme poslednjeg osvežavanja', (
    tester,
  ) async {
    await pumpApp(tester, location: '/fields');

    expect(find.text(connectedMessage), findsOneWidget);
    expect(find.text(refreshedAtMessage(_refreshedAt)), findsOneWidget);
  });

  testWidgets('prekid veze se vidi bez akcije korisnika, na listi i detalju', (
    tester,
  ) async {
    await pumpApp(tester, location: '/reservations');

    reachability.add(false);
    await tester.pumpAndSettle();

    expect(find.text(noServerConnectionMessage), findsOneWidget);
    expect(find.text(refreshedAtMessage(_refreshedAt)), findsOneWidget);

    await tester.tap(find.byType(Card).first);
    await tester.pumpAndSettle();

    expect(find.text(noServerConnectionMessage), findsOneWidget);
  });

  testWidgets('kada se veza vrati, red šalje izmenu bez akcije korisnika', (
    tester,
  ) async {
    await pumpApp(tester, location: '/fields/1');
    reachability.add(false);
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.schedule), findsOneWidget);
    expect(sender.sent, hasLength(1));

    sender.reachable = true;
    reachability.add(true);
    await tester.pumpAndSettle();

    expect(sender.sent, hasLength(2));
    expect(find.byIcon(Icons.schedule), findsNothing);
    expect(find.text(connectedMessage), findsOneWidget);
    expect(find.byType(SyncStatus), findsOneWidget);
  });
}
