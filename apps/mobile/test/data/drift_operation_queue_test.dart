import 'dart:collection';
import 'dart:io';

import 'package:contract/contract.dart';
import 'package:domain/domain.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messages/messages.dart';
import 'package:mobile/data/local/app_database.dart';
import 'package:mobile/data/local/drift_operation_queue.dart';

final class ScriptedSender implements OperationSender {
  ScriptedSender(Iterable<SendOutcome> outcomes)
    : _outcomes = Queue.of(outcomes);

  final Queue<SendOutcome> _outcomes;
  final sent = <(OfflineOperation, String)>[];

  @override
  Future<SendOutcome> send(
    OfflineOperation operation, {
    required String idempotencyKey,
  }) async {
    sent.add((operation, idempotencyKey));
    return _outcomes.isEmpty ? const Delivered() : _outcomes.removeFirst();
  }
}

void main() {
  // Test sa gašenjem otvara bazu dvaput, ali uvek nad istom datotekom i redom.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final at = DateTime(2026, 12, 3, 14);
  UserId? signedIn = const UserId(1);
  late AppDatabase database;

  DriftOperationQueue queueWith(ScriptedSender sender, {AppDatabase? on}) =>
      DriftOperationQueue(
        database: on ?? database,
        sender: sender,
        currentUser: () => signedIn,
        clock: () => at,
      );

  setUp(() {
    signedIn = const UserId(1);
    database = AppDatabase.inMemory();
  });
  tearDown(() => database.close());

  group('trajni red operacija', () {
    test(
      'operacija dobija ključ pri upisu i šalje ga uz svaki pokušaj',
      () async {
        final sender = ScriptedSender([const TryLater('nema veze')]);
        final queue = queueWith(sender);
        final queued = await queue.enqueue(const AddFavorite(FieldId(4)));

        await queue.send();
        await queue.send();

        expect(sender.sent.map((sent) => sent.$2), [queued.key, queued.key]);
        expect(queued.key, matches(RegExp(r'^[0-9a-f-]{36}$')));
        expect(await queue.watchQueue().first, isEmpty);
      },
    );

    test('brisanje naloga briše i neposlate operacije, ali samo tog korisnika', () async {
      final queue = queueWith(ScriptedSender([]));
      await queue.enqueue(const AddFavorite(FieldId(4)));
      signedIn = const UserId(2);
      final other = await queue.enqueue(const AddFavorite(FieldId(5)));

      await queue.discardAll(const UserId(1));

      expect((await queue.watchQueue().first).single.key, other.key);
      signedIn = const UserId(1);
      expect(await queue.watchQueue().first, isEmpty);
    });

    test('ekran odmah vidi operaciju kao onu koja čeka slanje', () async {
      final queue = queueWith(ScriptedSender([]));
      final seen = <List<QueuedOperation>>[];
      final subscription = queue.watchQueue().listen(seen.add);
      await pumpEventQueue();

      final queued = await queue.enqueue(const AddFavorite(FieldId(4)));
      await pumpEventQueue();

      expect(seen.first, isEmpty);
      final shown = seen.last.single;
      expect(shown.key, queued.key);
      expect((shown.isWaiting, shown.attempts, shown.createdAt), (true, 0, at));
      expect(shown.operation, const AddFavorite(FieldId(4)));
      await subscription.cancel();
    });

    test('red šalje redom i staje kada server nije dostupan', () async {
      final sender = ScriptedSender([
        const Delivered(),
        const TryLater('nema veze'),
      ]);
      final queue = queueWith(sender);
      await queue.enqueue(const AddFavorite(FieldId(1)));
      await queue.enqueue(const AddFavorite(FieldId(2)));
      await queue.enqueue(const AddFavorite(FieldId(3)));

      await queue.send();

      final left = await queue.watchQueue().first;
      expect(left.map((operation) => operation.operation), [
        const AddFavorite(FieldId(2)),
        const AddFavorite(FieldId(3)),
      ]);
      expect(left.first.attempts, 1);
      expect(sender.sent, hasLength(2));
    });

    test('svaka vrsta operacije se čuva i čita nepromenjena', () async {
      final sender = ScriptedSender([
        const TryLater('x'),
        const TryLater('x'),
        const TryLater('x'),
        const TryLater('x'),
      ]);
      final queue = queueWith(sender);
      const operations = <OfflineOperation>[
        AddFavorite(FieldId(1)),
        RemoveFavorite(FieldId(2)),
        RateField(reservationId: ReservationId(3), rating: 4, comment: 'Dobro'),
        CancelOwnReservation(
          reservationId: ReservationId(5),
          expectedStatus: ReservationStatus.pending,
        ),
      ];
      for (final operation in operations) {
        await queue.enqueue(operation);
      }

      final stored = await queue.watchQueue().first;

      expect(stored.map((queued) => queued.operation), operations);
    });

    test('odbijena operacija ostaje vidljiva sa razlogom, ne šalje se ponovo i nestaje tek kada je korisnik vidi', () async {
      const reason = ServerRejectedException(
        ErrorDto(
          code: ErrorCodes.invalidStatusTransition,
          details: {'status': 'confirmed', 'changedBy': 'owner'},
        ),
      );
      final sender = ScriptedSender([const RefusedByServer(reason)]);
      final queue = queueWith(sender);
      final queued = await queue.enqueue(
        const RateField(reservationId: ReservationId(9), rating: 5),
      );

      await queue.send();
      await queue.send();

      final rejected = (await queue.watchQueue().first).single;
      expect(rejected.isRejected, isTrue);
      expect(rejected.rejection!.at, at);
      final stored = rejected.rejection!.reason as ServerRejectedException;
      expect(stored.error.code, ErrorCodes.invalidStatusTransition);
      expect(stored.error.details, reason.error.details);
      expect(sender.sent, hasLength(1));

      await queue.acknowledge(queued.key);
      expect(await queue.watchQueue().first, isEmpty);
    });

    test('oštećen razlog odbijanja ne ruši čitanje reda', () async {
      final sender = ScriptedSender([const RefusedByServer('x')]);
      final queue = queueWith(sender);
      final first = await queue.enqueue(const AddFavorite(FieldId(1)));
      await queue.send();
      await (database.update(
        database.queuedOperations,
      )..where((row) => row.key.equals(first.key))).write(
        const QueuedOperationsCompanion(rejection: Value('{nije json')),
      );

      final read = await queue.watchQueue().first;

      expect(read, hasLength(1));
      expect(read.single.isRejected, isTrue);
      expect(read.single.rejection!.reason, isNull);
    });

    test('potvrda ne briše operaciju koja još čeka slanje', () async {
      final queue = queueWith(ScriptedSender([const TryLater('x')]));
      final queued = await queue.enqueue(const AddFavorite(FieldId(1)));

      await queue.acknowledge(queued.key);

      expect(await queue.watchQueue().first, hasLength(1));
    });

    test(
      'operacije drugog korisnika se ne vide i ne šalju u njegovo ime',
      () async {
        final sender = ScriptedSender([]);
        final queue = queueWith(sender);
        await queue.enqueue(const AddFavorite(FieldId(1)));

        signedIn = const UserId(2);
        await queue.send();
        expect(await queue.watchQueue().first, isEmpty);
        expect(sender.sent, isEmpty);

        signedIn = null;
        await expectLater(
          queue.enqueue(const AddFavorite(FieldId(2))),
          throwsStateError,
        );

        signedIn = const UserId(1);
        await queue.send();
        expect(sender.sent.single.$1, const AddFavorite(FieldId(1)));
      },
    );

    test('istekla prijava zaustavlja red bez gubitka operacije', () async {
      final queue = queueWith(ScriptedSender([const SignInRequired()]));
      await queue.enqueue(
        const CancelOwnReservation(
          reservationId: ReservationId(5),
          expectedStatus: ReservationStatus.pending,
        ),
      );

      await queue.send();

      expect((await queue.watchQueue().first).single.isWaiting, isTrue);
    });

    test(
      'red koji ova verzija ne razume ne zaustavlja ostale i ne briše se',
      () async {
        final sender = ScriptedSender([]);
        final queue = queueWith(sender);
        await database.customStatement(
          "INSERT INTO queued_operations (key, user_id, kind, payload, created_at) VALUES ('stara', 1, 'nepoznata', '{}', 0)",
        );
        await queue.enqueue(const AddFavorite(FieldId(1)));

        await queue.send();

        expect(sender.sent.single.$1, const AddFavorite(FieldId(1)));
        final rows = await database.select(database.queuedOperations).get();
        expect(rows.map((row) => row.key), ['stara']);
      },
    );
  });

  group('preživljava gašenje aplikacije', () {
    late Directory folder;

    setUp(() => folder = Directory.systemTemp.createTempSync('terenzo_queue'));
    tearDown(() => folder.deleteSync(recursive: true));

    AppDatabase open() =>
        AppDatabase(NativeDatabase(File('${folder.path}/terenzo.sqlite')));

    test('posle ponovnog pokretanja red šalje isto što je ostalo, sa istim ključem', () async {
      final first = open();
      final firstQueue = queueWith(
        ScriptedSender([const TryLater('nema veze')]),
        on: first,
      );
      final queued = await firstQueue.enqueue(
        const CancelOwnReservation(
          reservationId: ReservationId(8),
          expectedStatus: ReservationStatus.pending,
        ),
      );
      await firstQueue.send();
      await first.close();

      final second = open();
      final sender = ScriptedSender([]);
      final secondQueue = queueWith(sender, on: second);
      final restored = (await secondQueue.watchQueue().first).single;
      await secondQueue.send();

      expect(restored.key, queued.key);
      expect(restored.attempts, 1);
      expect(restored.createdAt, at);
      expect(sender.sent.single, (restored.operation, queued.key));
      expect(await secondQueue.watchQueue().first, isEmpty);
      await second.close();
    });

    test('odbijena operacija se vidi i posle pokretanja', () async {
      final first = open();
      final firstQueue = queueWith(
        ScriptedSender([
          const RefusedByServer(
            ServerRejectedException(ErrorDto(code: ErrorCodes.alreadyRated)),
          ),
        ]),
        on: first,
      );
      await firstQueue.enqueue(
        const RateField(reservationId: ReservationId(2), rating: 3),
      );
      await firstQueue.send();
      await first.close();

      final second = open();
      final secondQueue = queueWith(ScriptedSender([]), on: second);

      final rejected = (await secondQueue.watchQueue().first).single;
      expect(rejected.isRejected, isTrue);
      expect(
        (rejected.rejection!.reason as ServerRejectedException).error.code,
        ErrorCodes.alreadyRated,
      );
      await second.close();
    });
  });
}
