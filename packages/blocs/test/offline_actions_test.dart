import 'dart:async';

import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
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
  final at = DateTime(2026, 12, 6, 12);
  const user = UserId(1);
  late _Sender sender;
  late InMemoryOperationQueue queue;
  late InMemoryFavoritesFeed feed;
  var serverFavorites = <FieldId>{const FieldId(1)};

  setUp(() {
    sender = _Sender();
    serverFavorites = {const FieldId(1)};
    queue = InMemoryOperationQueue(sender: sender, currentUser: () => user, clock: () => at);
    feed = InMemoryFavoritesFeed(load: () async => serverFavorites, clock: () => at);
  });

  Future<void> settle() => pumpEventQueue(times: 50);

  group('FavoritesBloc', () {
    FavoritesBloc create() => FavoritesBloc(feed: feed, queue: queue, nudge: queue.send);

    test('posle pokretanja pokazuje omiljene sa servera i vreme osvežavanja', () async {
      final bloc = create()..add(const FavoritesStarted());
      await settle();

      expect(bloc.state.hasData, isTrue);
      expect(bloc.state.favorites, {const FieldId(1)});
      expect(bloc.state.refreshedAt, at);
      expect(bloc.state.waiting, isEmpty);
      await bloc.close();
    });

    test('bez mreže dodavanje se odmah vidi uz oznaku „čeka slanje“, a operacija ostaje u redu', () async {
      final bloc = create()..add(const FavoritesStarted());
      await settle();

      bloc.add(const FavoriteToggled(FieldId(2)));
      await settle();

      expect(bloc.state.favorites, {const FieldId(1), const FieldId(2)});
      expect(bloc.state.isWaiting(const FieldId(2)), isTrue);
      expect(bloc.state.isWaiting(const FieldId(1)), isFalse);
      expect((await queue.watchQueue().first).single.operation, const AddFavorite(FieldId(2)));
      await bloc.close();
    });

    test('uklanjanje se takođe vidi odmah, a ponovni dodir vraća omiljeni', () async {
      final bloc = create()..add(const FavoritesStarted());
      await settle();

      bloc.add(const FavoriteToggled(FieldId(1)));
      await settle();
      expect(bloc.state.favorites, isEmpty);
      expect(bloc.state.isWaiting(const FieldId(1)), isTrue);

      bloc.add(const FavoriteToggled(FieldId(1)));
      await settle();
      expect(bloc.state.favorites, {const FieldId(1)});
      await bloc.close();
    });

    test('kada veza stigne, operacija prolazi, oznaka nestaje i stanje dolazi sa servera', () async {
      final bloc = create()..add(const FavoritesStarted());
      await settle();
      bloc.add(const FavoriteToggled(FieldId(2)));
      await settle();

      sender.outcome = const Delivered();
      serverFavorites = {const FieldId(1), const FieldId(2)};
      await queue.send();
      await feed.refreshFavorites();
      await settle();

      expect(bloc.state.waiting, isEmpty);
      expect(bloc.state.favorites, {const FieldId(1), const FieldId(2)});
      expect(sender.sent.map((sent) => sent.$1), contains(const AddFavorite(FieldId(2))));
      await bloc.close();
    });

    test('neuspelo osvežavanje ne ruši ekran, a operacije se i dalje upisuju', () async {
      feed = InMemoryFavoritesFeed(load: () async => throw StateError('nema veze'), clock: () => at);
      final bloc = create()..add(const FavoritesStarted());
      await settle();

      bloc.add(const FavoriteToggled(FieldId(3)));
      await settle();

      expect(bloc.state.hasData, isFalse);
      expect(bloc.state.favorites, {const FieldId(3)});
      await bloc.close();
    });
  });

  group('FieldRatingBloc', () {
    Reservation reservation(ReservationStatus status) => Reservation(
      id: const ReservationId(7),
      fieldId: const FieldId(1),
      userId: user,
      startTime: at.subtract(const Duration(days: 1)),
      endTime: at.subtract(const Duration(days: 1)).add(const Duration(hours: 1)),
      totalPrice: 3000,
      status: status,
      createdAt: at,
    );

    FieldRatingBloc create() => FieldRatingBloc(queue: queue, nudge: queue.send)..add(const FieldRatingStarted());

    test('ocena završene rezervacije bez mreže ulazi u red i čeka slanje', () async {
      final bloc = create();
      await settle();

      bloc.add(FieldRatingSubmitted(reservation: reservation(ReservationStatus.completed), rating: 5, comment: 'Odlično'));
      await settle();

      expect(bloc.state.isWaiting(const ReservationId(7)), isTrue);
      expect(bloc.state.error, isNull);
      expect(
        (await queue.watchQueue().first).single.operation,
        const RateField(reservationId: ReservationId(7), rating: 5, comment: 'Odlično'),
      );
      await bloc.close();
    });

    test('kada ocena stigne na server, ekran dobija rezervaciju sa dodeljenom ocenom', () async {
      var delivered = 0;
      sender.outcome = const Delivered();
      final bloc = FieldRatingBloc(queue: queue, nudge: queue.send, onDelivered: () async => delivered++)
        ..add(const FieldRatingStarted());
      await settle();

      bloc.add(FieldRatingSubmitted(reservation: reservation(ReservationStatus.completed), rating: 5));
      await settle();
      await queue.send();
      await settle();

      expect(delivered, 1);
      await bloc.close();
    });

    test('rezervacija koja nije završena ili ocena van opsega se ne upisuju u red', () async {
      final bloc = create();
      await settle();

      bloc.add(FieldRatingSubmitted(reservation: reservation(ReservationStatus.confirmed), rating: 4));
      await settle();
      final notFinished = bloc.state.error;
      bloc.add(FieldRatingSubmitted(reservation: reservation(ReservationStatus.completed), rating: 9));
      await settle();

      expect(notFinished, const RatingNotAllowed().message);
      expect(bloc.state.error, const InvalidRating().message);
      expect(await queue.watchQueue().first, isEmpty);
      await bloc.close();
    });

    test('druga ocena iste rezervacije dok prva čeka se ne upisuje', () async {
      final bloc = create();
      await settle();
      final completed = reservation(ReservationStatus.completed);

      bloc.add(FieldRatingSubmitted(reservation: completed, rating: 5));
      await settle();
      bloc.add(FieldRatingSubmitted(reservation: completed, rating: 1));
      await settle();

      expect(bloc.state.error, const AlreadyRated().message);
      expect(await queue.watchQueue().first, hasLength(1));
      await bloc.close();
    });
  });
}
