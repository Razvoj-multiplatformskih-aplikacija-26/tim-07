import 'dart:async';

import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

final class _Server implements OperationSender {
  final applied = <String>{};
  final keys = <String>[];
  var reachable = true;
  var dropNextAnswer = false;

  @override
  Future<SendOutcome> send(OfflineOperation operation, {required String idempotencyKey}) async {
    keys.add(idempotencyKey);
    if (!reachable) return const TryLater('offline');
    final replayed = !applied.add(idempotencyKey);
    if (dropNextAnswer) {
      dropNextAnswer = false;
      return const TryLater('connection reset');
    }
    return Delivered(replayed: replayed);
  }
}

Timer _noTimer(Duration delay, void Function() run) => Timer(Duration.zero, () {})..cancel();

void main() {
  const user = UserId(1);

  InMemoryOperationQueue queueOn(OperationSender sender, [List<QueuedOperation> stored = const []]) =>
      InMemoryOperationQueue(
        sender: sender,
        currentUser: () => user,
        clock: () => DateTime(2026, 12, 3),
        stored: stored,
      );

  test('odgovor se izgubi posle upisa: operacija ostaje, ide ponovo sa istim ključem, efekat je jedan', () async {
    final server = _Server()..dropNextAnswer = true;
    final queue = queueOn(server);
    final queued = await queue.enqueue(const AddFavorite(FieldId(3)));

    await queue.send();
    final afterLoss = await queue.watchQueue().first;
    await queue.send();

    expect(afterLoss.single.key, queued.key);
    expect(afterLoss.single.attempts, 1);
    expect(afterLoss.single.isWaiting, isTrue);
    expect(server.keys, [queued.key, queued.key]);
    expect(server.applied, {queued.key});
    expect(await queue.watchQueue().first, isEmpty);
  });

  test('gašenje sa operacijom u redu: posle pokretanja stiže sa istim ključem', () async {
    final server = _Server()..reachable = false;
    final before = queueOn(server);
    final runner = QueueRunner(queue: before, startTimer: _noTimer);
    final queued = await before.enqueue(const CancelOwnReservation(
      reservationId: ReservationId(8),
      expectedStatus: ReservationStatus.pending,
    ));
    await runner.start();
    runner.stop();
    final onDisk = before.stored;

    server.reachable = true;
    final after = queueOn(server, onDisk);
    await QueueRunner(queue: after, startTimer: _noTimer).start();

    expect(onDisk.single.key, queued.key);
    expect(server.keys, [queued.key, queued.key]);
    expect(server.applied, {queued.key});
    expect(await after.watchQueue().first, isEmpty);
  });

  group('ponovljen odgovor: stanje se čita sa servera', () {
    late int favoriteReads;
    late int reservationReads;
    late int fieldReads;
    late RereadingSender sender;
    late _Server server;

    setUp(() {
      favoriteReads = reservationReads = fieldReads = 0;
      server = _Server();
      sender = RereadingSender(
        inner: server,
        fields: InMemoryFieldsFeed(load: () async {
          fieldReads++;
          return const [];
        }),
        reservations: InMemoryMyReservationsFeed(load: () async {
          reservationReads++;
          return const [];
        }),
        favorites: InMemoryFavoritesFeed(load: () async {
          favoriteReads++;
          return const {};
        }),
      );
    });

    test('prvi odgovor ne traži novo čitanje, ponovljen traži', () async {
      await sender.send(const AddFavorite(FieldId(1)), idempotencyKey: 'k');
      expect(favoriteReads, 0);

      await sender.send(const AddFavorite(FieldId(1)), idempotencyKey: 'k');
      expect(favoriteReads, 1);
    });

    test('svaka operacija osvežava ono što je promenila', () async {
      const rate = RateField(reservationId: ReservationId(7), rating: 5);
      const cancel = CancelOwnReservation(reservationId: ReservationId(8), expectedStatus: ReservationStatus.confirmed);
      server.applied.addAll(['r', 'c']);

      await sender.send(rate, idempotencyKey: 'r');
      expect((reservationReads, fieldReads, favoriteReads), (1, 1, 0));

      await sender.send(cancel, idempotencyKey: 'c');
      expect((reservationReads, fieldReads, favoriteReads), (2, 1, 0));
    });

    test('neuspelo čitanje ne vraća operaciju u red', () async {
      final failing = RereadingSender(
        inner: server..applied.add('k'),
        fields: InMemoryFieldsFeed(load: () async => const []),
        reservations: InMemoryMyReservationsFeed(load: () async => const []),
        favorites: InMemoryFavoritesFeed(load: () => Future.error(StateError('offline'))),
      );

      expect(await failing.send(const RemoveFavorite(FieldId(1)), idempotencyKey: 'k'), isA<Delivered>());
    });
  });
}
