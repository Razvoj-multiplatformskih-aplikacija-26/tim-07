import 'dart:async';

import 'package:blocs/blocs.dart';
import 'package:contract/contract.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messages/messages.dart';
import 'package:mobile/data/local/app_database.dart';
import 'package:mobile/data/local/drift_feeds.dart';
import 'package:mobile/data/local/sync_state.dart';

final class _Fields implements SportsFieldRepository {
  List<SportsField> fields = [];
  Object? failure;

  @override
  Future<List<SportsField>> getPublicFields() async =>
      failure == null ? fields : throw failure!;

  @override
  Future<SportsField?> getFieldById(FieldId id) async => failure == null
      ? fields.where((field) => field.id == id).firstOrNull
      : throw failure!;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Reservations implements ReservationRepository {
  List<Reservation> reservations = [];
  Object? failure;

  @override
  Future<List<Reservation>> getReservationsByUser(UserId userId) async =>
      failure == null
      ? [
          for (final reservation in reservations)
            if (reservation.userId == userId) reservation,
        ]
      : throw failure!;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Favorites implements FavoriteRepository {
  Set<FieldId> favorites = {};
  Object? failure;

  @override
  Future<Set<FieldId>> getFavorites() async =>
      failure == null ? favorites : throw failure!;

  @override
  Future<void> addFavorite(FieldId id) async {}

  @override
  Future<void> removeFavorite(FieldId id) async {}
}

final class _SlowFavorites implements FavoriteRepository {
  _SlowFavorites(this._answer);

  final Future<Set<FieldId>> _answer;

  @override
  Future<Set<FieldId>> getFavorites() => _answer;

  @override
  Future<void> addFavorite(FieldId id) async {}

  @override
  Future<void> removeFavorite(FieldId id) async {}
}

void main() {
  final at = DateTime(2026, 12, 6, 12);
  final fields = DemoData.fields.take(3).toList();
  UserId? signedIn = const UserId(1);
  late AppDatabase database;

  setUp(() {
    signedIn = const UserId(1);
    database = AppDatabase.inMemory();
  });
  tearDown(() => database.close());

  Reservation reservation(int id, int user, DateTime start) => Reservation(
    id: ReservationId(id),
    fieldId: const FieldId(1),
    userId: UserId(user),
    startTime: start,
    endTime: start.add(const Duration(hours: 1)),
    totalPrice: 3000,
    status: ReservationStatus.confirmed,
    createdAt: at,
  );

  group('tereni iz lokalne baze', () {
    late _Fields server;
    late DriftFieldsFeed feed;

    setUp(() {
      server = _Fields()..fields = fields;
      feed = DriftFieldsFeed(
        database: database,
        repository: server,
        clock: () => at,
      );
    });

    test('pre prvog osvežavanja nema podataka, posle osvežavanja ekran ih dobija kroz tok', () async {
      final seen = <Synced<List<SportsField>>?>[];
      final subscription = feed.watchFields().listen(seen.add);
      await pumpEventQueue();

      await feed.refreshFields();
      await pumpEventQueue();

      expect(seen.first, isNull);
      expect(
        seen.last!.value.map((field) => field.id),
        unorderedEquals(fields.map((field) => field.id)),
      );
      expect(seen.last!.refreshedAt, at);
      await subscription.cancel();
    });

    test('upisano se čita istim mapiranjem kao sa mreže', () async {
      await feed.refreshFields();

      final stored = (await feed.watchFields().first)!.value.singleWhere(
        (field) => field.id == fields.first.id,
      );

      expect(stored.name, fields.first.name);
      expect(stored.pricePerHour, fields.first.pricePerHour);
      expect(stored.location, fields.first.location);
    });

    test(
      'neuspelo osvežavanje ne briše podatke i beleži razlog, uspešno ga briše',
      () async {
        await feed.refreshFields();
        server.failure = const ServerUnreachableException();

        await expectLater(
          feed.refreshFields(),
          throwsA(isA<ServerUnreachableException>()),
        );

        expect((await feed.watchFields().first)!.value, hasLength(3));
        final status = await SyncLog(database).read(SyncScope.fields);
        expect(status.refreshedAt, at);
        expect(status.failure, isA<ServerUnreachableException>());

        server.failure = null;
        await feed.refreshFields();
        expect(
          (await SyncLog(database).read(SyncScope.fields)).failure,
          isNull,
        );
      },
    );

    test(
      'osvežavanje bez ijednog uspeha ne daje podatke, ali pamti razlog',
      () async {
        server.failure = const ServerRejectedException(
          ErrorDto(code: ErrorCodes.internal),
        );

        await expectLater(
          feed.refreshFields(),
          throwsA(isA<ServerRejectedException>()),
        );

        expect(await feed.watchFields().first, isNull);
        expect(
          (await SyncLog(database).read(SyncScope.fields)).failure,
          isA<ServerRejectedException>(),
        );
      },
    );

    test('teren koji je nestao sa servera nestaje i lokalno', () async {
      await feed.refreshFields();
      server.fields = fields.take(1).toList();

      await feed.refreshFields();

      expect((await feed.watchFields().first)!.value.map((field) => field.id), [
        fields.first.id,
      ]);
    });

    test('detalj se čuva posebno i ostaje posle osvežavanja liste', () async {
      await feed.refreshField(fields.last.id);
      expect((await feed.watchField(fields.last.id).first)!.id, fields.last.id);
      expect(await feed.watchFields().first, isNull);

      server.fields = fields.take(1).toList();
      await feed.refreshFields();

      expect((await feed.watchField(fields.last.id).first)!.id, fields.last.id);
      expect((await feed.watchFields().first)!.value, hasLength(1));
    });

    test('odjava briše tereni i stanje sinhronizacije', () async {
      await feed.refreshFields();

      await feed.clear();

      expect(await feed.watchFields().first, isNull);
      expect(await feed.watchField(fields.first.id).first, isNull);
    });
  });

  group('moje rezervacije iz lokalne baze', () {
    late _Reservations server;
    late DriftMyReservationsFeed feed;

    setUp(() {
      server = _Reservations()
        ..reservations = [
          reservation(1, 1, at.add(const Duration(days: 2))),
          reservation(2, 1, at.subtract(const Duration(days: 10))),
          reservation(3, 1, at.subtract(const Duration(days: 45))),
          reservation(4, 2, at.add(const Duration(days: 1))),
        ];
      feed = DriftMyReservationsFeed(
        database: database,
        repository: server,
        currentUser: () => signedIn,
        clock: () => at,
      );
    });

    test(
      'čuva buduće i završene iz poslednjih 30 dana, samo korisnikove',
      () async {
        await feed.refreshReservations();

        final stored = (await feed.watchReservations().first)!;

        expect(stored.value.map((r) => r.id.value), [2, 1]);
        expect(stored.refreshedAt, at);
        expect(
          (await feed.watchReservation(const ReservationId(1)).first)!.userId,
          const UserId(1),
        );
      },
    );

    test('neuspelo osvežavanje ostavlja rezervacije i razlog', () async {
      await feed.refreshReservations();
      server.failure = const ServerUnreachableException();

      await expectLater(
        feed.refreshReservations(),
        throwsA(isA<ServerUnreachableException>()),
      );

      expect((await feed.watchReservations().first)!.value, hasLength(2));
      final status = await SyncLog(database)
          .read(SyncScope.reservations(const UserId(1)));
      expect(status.failure, isA<ServerUnreachableException>());
    });

    test('drugi korisnik na istom uređaju ne vidi tuđe rezervacije', () async {
      await feed.refreshReservations();

      signedIn = const UserId(2);

      expect(await feed.watchReservations().first, isNull);
      expect(await feed.watchReservation(const ReservationId(1)).first, isNull);
      await feed.refreshReservations();
      expect(
        (await feed.watchReservations().first)!.value.map((r) => r.id.value),
        [4],
      );

      signedIn = const UserId(1);
      expect(
        (await feed.watchReservations().first)!.value.map((r) => r.id.value),
        [2, 1],
      );
    });

    test('put menja postojeću rezervaciju odmah, a osvežavanje vraća stanje sa servera', () async {
      await feed.refreshReservations();
      final original = reservation(1, 1, at.add(const Duration(days: 2)));
      await feed.put(
        Reservation(
          id: original.id,
          fieldId: original.fieldId,
          userId: original.userId,
          startTime: original.startTime,
          endTime: original.endTime,
          totalPrice: original.totalPrice,
          status: ReservationStatus.cancelled,
          createdAt: at,
        ),
      );

      expect(
        (await feed.watchReservation(original.id).first)!.status,
        ReservationStatus.cancelled,
      );

      await feed.refreshReservations();
      expect(
        (await feed.watchReservation(original.id).first)!.status,
        ReservationStatus.confirmed,
      );
    });

    test('odjava briše rezervacije svih korisnika', () async {
      await feed.refreshReservations();

      await feed.clear();

      expect(await feed.watchReservations().first, isNull);
      expect(await database.select(database.cachedReservations).get(), isEmpty);
    });
  });

  group('omiljeni iz lokalne baze', () {
    late _Favorites server;
    late DriftFavoritesFeed feed;

    setUp(() {
      server = _Favorites()..favorites = {const FieldId(1), const FieldId(2)};
      feed = DriftFavoritesFeed(
        database: database,
        repository: server,
        currentUser: () => signedIn,
        clock: () => at,
      );
    });

    test('odgovor koji stigne posle odjave se ne upisuje', () async {
      final slow = Completer<Set<FieldId>>();
      final feed = DriftFavoritesFeed(
        database: database,
        repository: _SlowFavorites(slow.future),
        currentUser: () => signedIn,
        clock: () => at,
      );

      final refreshing = feed.refreshFavorites();
      signedIn = null;
      slow.complete({const FieldId(1)});
      await refreshing;

      final stored = await database.select(database.favoriteFields).get();
      expect(stored, isEmpty);
    });

    test('osvežavanje upisuje omiljene, ekran ih dobija kroz tok', () async {
      final seen = <Synced<Set<FieldId>>?>[];
      final subscription = feed.watchFavorites().listen(seen.add);
      await pumpEventQueue();

      await feed.refreshFavorites();
      await pumpEventQueue();

      expect(seen.first, isNull);
      expect(seen.last!.value, {const FieldId(1), const FieldId(2)});
      await subscription.cancel();
    });

    test(
      'mark menja odmah, a neuspelo osvežavanje ne vraća stare podatke nazad',
      () async {
        await feed.refreshFavorites();
        await feed.mark(const FieldId(3), favorite: true);
        await feed.mark(const FieldId(1), favorite: false);
        await feed.mark(const FieldId(3), favorite: true);
        server.failure = const ServerUnreachableException();

        await expectLater(
          feed.refreshFavorites(),
          throwsA(isA<ServerUnreachableException>()),
        );

        expect((await feed.watchFavorites().first)!.value, {
          const FieldId(2),
          const FieldId(3),
        });
      },
    );

    test('uspešno osvežavanje vraća stanje sa servera', () async {
      await feed.refreshFavorites();
      await feed.mark(const FieldId(3), favorite: true);

      await feed.refreshFavorites();

      expect((await feed.watchFavorites().first)!.value, {
        const FieldId(1),
        const FieldId(2),
      });
    });

    test('svaki korisnik ima svoje, a odjava briše sve', () async {
      await feed.refreshFavorites();
      signedIn = const UserId(2);
      expect(await feed.watchFavorites().first, isNull);

      signedIn = const UserId(1);
      await feed.clear();

      expect(await feed.watchFavorites().first, isNull);
      expect(await database.select(database.favoriteFields).get(), isEmpty);
    });
  });
}
