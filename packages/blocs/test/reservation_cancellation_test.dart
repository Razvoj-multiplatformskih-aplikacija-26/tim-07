import 'dart:async';

import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:messages/messages.dart';
import 'package:test/test.dart';

final class _Sender implements OperationSender {
  SendOutcome outcome = const TryLater('nema veze');
  final sent = <(OfflineOperation, String)>[];

  @override
  Future<SendOutcome> send(OfflineOperation operation, {required String idempotencyKey}) async {
    sent.add((operation, idempotencyKey));
    return outcome;
  }
}

void main() {
  final now = DateTime(2026, 12, 6, 12);
  const user = UserId(1);
  late _Sender sender;
  late InMemoryOperationQueue queue;
  var delivered = 0;

  setUp(() {
    sender = _Sender();
    delivered = 0;
    queue = InMemoryOperationQueue(sender: sender, currentUser: () => user, clock: () => now);
  });

  Future<void> settle() => pumpEventQueue(times: 50);

  Reservation reservation({
    int id = 5,
    ReservationStatus status = ReservationStatus.pending,
    Duration startsIn = const Duration(days: 2),
  }) => Reservation(
    id: ReservationId(id),
    fieldId: const FieldId(1),
    userId: user,
    startTime: now.add(startsIn),
    endTime: now.add(startsIn).add(const Duration(hours: 1)),
    totalPrice: 3000,
    status: status,
    createdAt: now,
  );

  Future<ReservationCancellationBloc> started() async {
    final bloc = ReservationCancellationBloc(
      queue: queue,
      nudge: queue.send,
      onDelivered: () async => delivered++,
      clock: () => now,
    )..add(const ReservationCancellationStarted());
    await settle();
    return bloc;
  }

  group('ReservationCancellationBloc', () {
    test('otkazivanje bez mreže ulazi u red sa stanjem koje je korisnik video i čeka slanje', () async {
      final bloc = await started();

      bloc.add(ReservationCancellationRequested(reservation(status: ReservationStatus.confirmed)));
      await settle();

      expect(bloc.state.isWaiting(const ReservationId(5)), isTrue);
      expect(bloc.state.error, isNull);
      final queued = (await queue.watchQueue().first).single;
      expect(
        queued.operation,
        const CancelOwnReservation(reservationId: ReservationId(5), expectedStatus: ReservationStatus.confirmed),
      );
      expect(sender.sent.single.$2, queued.key);
      expect(queued.createdAt, now);
      await bloc.close();
    });

    test('rok od 5 sati proverava se lokalno: kasno otkazivanje se ne upisuje u red', () async {
      final bloc = await started();

      bloc.add(ReservationCancellationRequested(reservation(startsIn: const Duration(hours: 3))));
      await settle();

      expect(bloc.state.error, validationMessage(const CancellationDeadlineExpired()));
      expect(await queue.watchQueue().first, isEmpty);
      expect(sender.sent, isEmpty);
      await bloc.close();
    });

    test('rezervacija koja je već otkazana ili završena ne može da se otkaže', () async {
      final bloc = await started();

      bloc.add(ReservationCancellationRequested(reservation(status: ReservationStatus.cancelled)));
      await settle();

      expect(bloc.state.error, validationMessage(const InvalidReservationStatus()));
      expect(await queue.watchQueue().first, isEmpty);
      await bloc.close();
    });

    test('drugi dodir dok prvo čeka ne pravi drugu operaciju', () async {
      final bloc = await started();
      final target = reservation();

      bloc.add(ReservationCancellationRequested(target));
      await settle();
      bloc.add(ReservationCancellationRequested(target));
      await settle();

      expect(await queue.watchQueue().first, hasLength(1));
      await bloc.close();
    });

    test('kada otkazivanje stigne na server, oznaka nestaje i rezervacije se čitaju sa servera', () async {
      final bloc = await started();
      bloc.add(ReservationCancellationRequested(reservation()));
      await settle();

      sender.outcome = const Delivered();
      await queue.send();
      await settle();

      expect(bloc.state.waiting, isEmpty);
      expect(delivered, 1);
      await bloc.close();
    });

    test('odbijeno otkazivanje (server nije dozvolio) ne traži ponovno čitanje i ne ostaje na čekanju', () async {
      final bloc = await started();
      bloc.add(ReservationCancellationRequested(reservation()));
      await settle();

      sender.outcome = const RefusedByServer('invalid_status_transition');
      await queue.send();
      await settle();

      expect(bloc.state.waiting, isEmpty);
      expect(delivered, 0);
      await bloc.close();
    });

    test('odjava zaboravlja stanje', () async {
      final bloc = await started();
      bloc.add(ReservationCancellationRequested(reservation()));
      await settle();

      bloc.add(const ReservationCancellationCleared());
      await settle();

      expect(bloc.state.waiting, isEmpty);
      await bloc.close();
    });
  });

  group('FavoritesBloc posle isporuke', () {
    test('operacija koja je stigla na server osvežava omiljene sa servera', () async {
      var refreshes = 0;
      var serverFavorites = <FieldId>{};
      final feed = InMemoryFavoritesFeed(
        load: () async {
          refreshes++;
          return serverFavorites;
        },
        clock: () => now,
      );
      final bloc = FavoritesBloc(feed: feed, queue: queue, nudge: queue.send)..add(const FavoritesStarted());
      await settle();
      final startRefreshes = refreshes;

      bloc.add(const FavoriteToggled(FieldId(2)));
      await settle();
      sender.outcome = const Delivered();
      serverFavorites = {const FieldId(2)};
      await queue.send();
      await settle();

      expect(refreshes, greaterThan(startRefreshes));
      expect(bloc.state.favorites, {const FieldId(2)});
      expect(bloc.state.waiting, isEmpty);
      await bloc.close();
    });
  });
}
