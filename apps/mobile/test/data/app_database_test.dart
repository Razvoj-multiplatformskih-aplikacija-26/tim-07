import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/local/app_database.dart';

void main() {
  late AppDatabase database;

  setUp(() => database = AppDatabase.inMemory());
  tearDown(() => database.close());

  QueuedOperationsCompanion queued(String key, {int user = 1}) =>
      QueuedOperationsCompanion.insert(
        key: key,
        userId: user,
        kind: 'add_favorite',
        payload: '{"fieldId":3}',
        createdAt: DateTime.utc(2026, 12, 6, 12),
      );

  group('lokalna baza', () {
    test(
      'red operacija čuva redosled nastanka i ne dozvoljava isti ključ dvaput',
      () async {
        await database.into(database.queuedOperations).insert(queued('b'));
        await database.into(database.queuedOperations).insert(queued('a'));

        final rows = await (database.select(
          database.queuedOperations,
        )..orderBy([(row) => OrderingTerm.asc(row.seq)])).get();

        expect(rows.map((row) => row.key), ['b', 'a']);
        expect(
          rows.every((row) => row.attempts == 0 && row.rejectedAt == null),
          isTrue,
        );
        await expectLater(
          database.into(database.queuedOperations).insert(queued('a')),
          throwsA(anything),
        );
      },
    );

    test('omiljeni su po korisniku, isti teren dvaput za istog korisnika nije moguć', () async {
      await database
          .into(database.favoriteFields)
          .insert(FavoriteFieldsCompanion.insert(userId: 1, fieldId: 3));
      await database
          .into(database.favoriteFields)
          .insert(FavoriteFieldsCompanion.insert(userId: 2, fieldId: 3));

      expect(
        await database.select(database.favoriteFields).get(),
        hasLength(2),
      );
      await expectLater(
        database
            .into(database.favoriteFields)
            .insert(FavoriteFieldsCompanion.insert(userId: 1, fieldId: 3)),
        throwsA(anything),
      );
    });

    test('stanje sinhronizacije pamti vreme osvežavanja i razlog neuspeha po ekranu', () async {
      await database
          .into(database.syncStates)
          .insertOnConflictUpdate(
            SyncStatesCompanion.insert(
              scope: 'fields',
              refreshedAt: Value(DateTime.utc(2026, 12, 6, 12)),
            ),
          );
      await database
          .into(database.syncStates)
          .insertOnConflictUpdate(
            SyncStatesCompanion.insert(
              scope: 'fields',
              failure: const Value('no_connection'),
            ),
          );

      final row = await (database.select(
        database.syncStates,
      )..where((state) => state.scope.equals('fields'))).getSingle();

      expect(row.failure, 'no_connection');
      expect(await database.select(database.syncStates).get(), hasLength(1));
    });
  });
}
