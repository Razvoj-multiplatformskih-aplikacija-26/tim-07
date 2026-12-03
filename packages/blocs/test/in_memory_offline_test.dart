import 'dart:collection';

import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

final class ScriptedSender implements OperationSender {
  ScriptedSender(Iterable<SendOutcome> outcomes) : _outcomes = Queue.of(outcomes);

  final Queue<SendOutcome> _outcomes;
  final sent = <(OfflineOperation, String)>[];

  @override
  Future<SendOutcome> send(OfflineOperation operation, {required String idempotencyKey}) async {
    sent.add((operation, idempotencyKey));
    return _outcomes.isEmpty ? const Delivered() : _outcomes.removeFirst();
  }
}

void main() {
  final at = DateTime(2026, 12, 3, 14);
  final field = DemoData.fields.first;

  group('feed iz memorije', () {
    test('pre prvog osvežavanja nema podataka, posle ima podatke i vreme osvežavanja', () async {
      final feed = InMemoryFieldsFeed(load: () async => [field], clock: () => at);
      final seen = <Synced<List<SportsField>>?>[];
      final subscription = feed.watchFields().listen(seen.add);

      await feed.refreshFields();
      await pumpEventQueue();

      expect(seen.first, isNull);
      expect(seen.last!.value, [field]);
      expect(seen.last!.refreshedAt, at);
      await subscription.cancel();
    });

    test('neuspelo osvežavanje baca grešku i ostavlja poslednje podatke', () async {
      var fail = false;
      final feed = InMemoryFieldsFeed(
        load: () async => fail ? throw StateError('nema veze') : [field],
        clock: () => at,
      );
      await feed.refreshFields();
      fail = true;

      await expectLater(feed.refreshFields(), throwsStateError);
      expect((await feed.watchFields().first)!.value, [field]);
    });

    test('detalj dolazi iz liste dok se posebno ne osveži, a odjava briše sve', () async {
      final feed = InMemoryFieldsFeed(load: () async => [field]);
      await feed.refreshFields();

      expect(await feed.watchField(field.id).first, field);
      await feed.clear();
      expect(await feed.watchField(field.id).first, isNull);
      expect(await feed.watchFields().first, isNull);
    });

    test('omiljeni se menjaju odmah, pre slanja', () async {
      final feed = InMemoryFavoritesFeed(load: () async => {const FieldId(1)});
      await feed.refreshFavorites();

      feed.mark(const FieldId(2), favorite: true);
      feed.mark(const FieldId(1), favorite: false);

      expect((await feed.watchFavorites().first)!.value, {const FieldId(2)});
    });
  });

  group('red operacija iz memorije', () {
    UserId? signedIn = const UserId(1);

    InMemoryOperationQueue queueWith(ScriptedSender sender) =>
        InMemoryOperationQueue(sender: sender, currentUser: () => signedIn, clock: () => at);

    setUp(() => signedIn = const UserId(1));

    test('operacija dobija ključ pri upisu i šalje ga uz svaki pokušaj', () async {
      final sender = ScriptedSender([const TryLater('nema veze')]);
      final queue = queueWith(sender);
      final queued = await queue.enqueue(const AddFavorite(FieldId(4)));

      await queue.send();
      await queue.send();

      expect(sender.sent.map((sent) => sent.$2), [queued.key, queued.key]);
      expect(await queue.watchQueue().first, isEmpty);
    });

    test('red šalje redom i staje kada server nije dostupan', () async {
      final sender = ScriptedSender([const Delivered(), const TryLater('nema veze')]);
      final queue = queueWith(sender);
      await queue.enqueue(const AddFavorite(FieldId(1)));
      await queue.enqueue(const AddFavorite(FieldId(2)));
      await queue.enqueue(const AddFavorite(FieldId(3)));

      await queue.send();

      final left = await queue.watchQueue().first;
      expect(left.map((operation) => operation.operation), [const AddFavorite(FieldId(2)), const AddFavorite(FieldId(3))]);
      expect(left.first.attempts, 1);
      expect(sender.sent, hasLength(2));
    });

    test('odbijena operacija ostaje vidljiva, ne šalje se ponovo i nestaje tek kada je korisnik vidi', () async {
      final sender = ScriptedSender([const RefusedByServer('already_rated')]);
      final queue = queueWith(sender);
      final queued = await queue.enqueue(const RateField(reservationId: ReservationId(9), rating: 5));

      await queue.send();
      await queue.send();

      final rejected = (await queue.watchQueue().first).single;
      expect((rejected.isRejected, rejected.rejection!.reason, rejected.rejection!.at), (true, 'already_rated', at));
      expect(sender.sent, hasLength(1));

      await queue.acknowledge(queued.key);
      expect(await queue.watchQueue().first, isEmpty);
    });

    test('operacije drugog korisnika se ne vide i ne šalju u njegovo ime', () async {
      final sender = ScriptedSender([]);
      final queue = queueWith(sender);
      await queue.enqueue(const AddFavorite(FieldId(1)));

      signedIn = const UserId(2);
      await queue.send();
      expect(await queue.watchQueue().first, isEmpty);
      expect(sender.sent, isEmpty);

      signedIn = null;
      await expectLater(queue.enqueue(const AddFavorite(FieldId(2))), throwsStateError);

      signedIn = const UserId(1);
      await queue.send();
      expect(sender.sent.single.$1, const AddFavorite(FieldId(1)));
    });

    test('istekla prijava zaustavlja red bez gubitka operacije', () async {
      final queue = queueWith(ScriptedSender([const SignInRequired()]));
      await queue.enqueue(const CancelOwnReservation(reservationId: ReservationId(5), expectedStatus: ReservationStatus.pending));

      await queue.send();

      expect((await queue.watchQueue().first).single.isWaiting, isTrue);
    });
  });
}
