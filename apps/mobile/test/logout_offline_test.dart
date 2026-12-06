import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:messages/messages.dart';
import 'package:mobile/data/mobile_auth.dart';
import 'package:mobile/data/mobile_availability_repository.dart';
import 'package:mobile/data/mobile_demo_data.dart';
import 'package:mobile/data/mobile_field_repository.dart';
import 'package:mobile/data/mobile_repository.dart';
import 'package:mobile/data/mobile_schedule_repository.dart';
import 'package:mobile/data/offline_services.dart';
import 'package:mobile/main.dart';

final class _Sender implements OperationSender {
  var reachable = false;
  final sent = <OfflineOperation>[];

  @override
  Future<SendOutcome> send(
    OfflineOperation operation, {
    required String idempotencyKey,
  }) async {
    if (!reachable) return const TryLater('nema veze');
    sent.add(operation);
    return const Delivered();
  }
}

final _first = MobileDemoData.accounts[0].user;
final _second = MobileDemoData.accounts[1].user;

void main() {
  late _Sender sender;
  late OfflineServices offline;

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(500, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    sender = _Sender();
    final reservations = createMobileRepository(delay: Duration.zero);
    final fieldRepository = createMobileFieldRepository(delay: Duration.zero);
    offline = OfflineServices(
      fields: InMemoryFieldsFeed(
        load: fieldRepository.getPublicFields,
        loadOne: fieldRepository.getFieldById,
      ),
      reservations: InMemoryMyReservationsFeed(
        load: () async => offline.user == null
            ? const []
            : reservations.getReservationsByUser(offline.user!),
      ),
      favorites: InMemoryFavoritesFeed(load: () async => const {}),
      queue: InMemoryOperationQueue(
        sender: sender,
        currentUser: () => offline.user,
      ),
    );
    final auth = createMobileAuthRepository(delay: Duration.zero);
    await auth.logIn(
      email: _first.email,
      password: MobileDemoData.demoPassword,
    );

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
        initialLocation: '/fields',
        offline: offline,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<T?> latest<T>(WidgetTester tester, Stream<T> stream) =>
      tester.runAsync(() => stream.first);

  AuthBloc auth(WidgetTester tester) =>
      tester.element(find.byType(Scaffold).first).read<AuthBloc>();

  Future<void> addFavoriteOffline(WidgetTester tester) async {
    await tester.tap(find.text('Arena Fudbal'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/fields');
    await tester.pumpAndSettle();
  }

  Future<void> openLogout(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Nalog').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Odjavi se'));
    await tester.pumpAndSettle();
  }

  Future<void> logIn(WidgetTester tester, AppUser user) async {
    auth(tester).add(
      AuthLoginRequested(
        email: user.email,
        password: MobileDemoData.demoPassword,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'odjava sa neposlatom izmenom kaže šta će biti s njom i može se odustati',
    (tester) async {
      await pumpApp(tester);
      await addFavoriteOffline(tester);

      await openLogout(tester);
      expect(find.text(unsentChangesMessage(1)), findsOneWidget);

      await tester.tap(find.text('Ostani prijavljen'));
      await tester.pumpAndSettle();
      expect(auth(tester).state.user, _first);
    },
  );

  testWidgets('odjava bez mreže briše podatke, a izmena čeka svog korisnika', (
    tester,
  ) async {
    await pumpApp(tester);
    await addFavoriteOffline(tester);
    expect(
      await latest(tester, offline.reservations.watchReservations()),
      isNotNull,
    );

    await openLogout(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Odjavi se'));
    await tester.pumpAndSettle();

    expect(auth(tester).state.user, isNull);
    expect(
      await latest(tester, offline.reservations.watchReservations()),
      isNull,
    );
    expect(await latest(tester, offline.favorites.watchFavorites()), isNull);

    sender.reachable = true;
    await logIn(tester, _second);
    expect(auth(tester).state.user, _second);
    expect(await latest(tester, offline.queue.watchQueue()), isEmpty);
    expect(sender.sent, isEmpty);

    await openLogout(tester);
    expect(auth(tester).state.user, isNull);

    await logIn(tester, _first);
    expect(sender.sent, [const AddFavorite(FieldId(1))]);
    expect(await latest(tester, offline.queue.watchQueue()), isEmpty);
  });
}
