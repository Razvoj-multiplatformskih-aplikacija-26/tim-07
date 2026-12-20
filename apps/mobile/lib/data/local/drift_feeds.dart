import 'dart:convert';

import 'package:contract/contract.dart';
import 'package:domain/domain.dart';
import 'package:drift/drift.dart';
import 'package:mapping/mapping.dart';
import 'package:mobile/data/local/app_database.dart';
import 'package:mobile/data/local/sync_state.dart';

/// Poslednji podaci iz baze, ponovo pročitani svaki put kada se jedna od [tables] promeni.
///
/// Ide kroz upit koji drift sam prati (`readsFrom`), jer drift tako ispravno čeka kraj transakcije u toku.
Stream<T> _watching<T>(
  AppDatabase database,
  Set<TableInfo<Table, Object?>> tables,
  Future<T> Function() read,
) => database
    .customSelect('SELECT 1', readsFrom: tables)
    .watch()
    .asyncMap((_) => read());

/// Tereni (KT3, odluke 3 i 14): osvežavanje čita sa servera i upisuje u bazu, ekran čita samo iz baze.
/// Kada osvežavanje ne uspe, podaci ostaju, a razlog se beleži u stanje sinhronizacije.
final class DriftFieldsFeed implements FieldsFeed {
  DriftFieldsFeed({
    required AppDatabase database,
    required this.repository,
    DateTime Function()? clock,
  }) : _database = database,
       _clock = clock ?? DateTime.now,
       _states = SyncLog(database);

  final AppDatabase _database;
  final SportsFieldRepository repository;
  final DateTime Function() _clock;
  final SyncLog _states;

  @override
  Stream<Synced<List<SportsField>>?> watchFields() => _watching(
    _database,
    {_database.cachedFields, _database.syncStates},
    () async {
      final refreshedAt = (await _states.read(SyncScope.fields)).refreshedAt;
      if (refreshedAt == null) return null;
      final rows =
          await (_database.select(_database.cachedFields)
                ..where((row) => row.listed.equals(true))
                ..orderBy([
                  (row) => OrderingTerm.asc(row.name),
                  (row) => OrderingTerm.asc(row.id),
                ]))
              .get();
      return Synced([
        for (final row in rows) ?_field(row),
      ], refreshedAt: refreshedAt);
    },
  );

  @override
  Stream<SportsField?> watchField(FieldId id) =>
      _watching(_database, {_database.cachedFields}, () async {
        final row = await (_database.select(
          _database.cachedFields,
        )..where((row) => row.id.equals(id.value))).getSingleOrNull();
        return row == null ? null : _field(row);
      });

  @override
  Future<void> refreshFields() async {
    final List<SportsField> fields;
    try {
      fields = await repository.getPublicFields();
    } on Object catch (error) {
      await _states.failed(SyncScope.fields, error);
      rethrow;
    }
    await _database.transaction(() async {
      await (_database.delete(
        _database.cachedFields,
      )..where((row) => row.listed.equals(true))).go();
      for (final field in fields) {
        await _store(field, listed: true);
      }
      await _states.succeeded(SyncScope.fields, _clock());
    });
  }

  @override
  Future<void> refreshField(FieldId id) async {
    final field = await repository.getFieldById(id);
    if (field == null) return;
    final existing = await (_database.select(
      _database.cachedFields,
    )..where((row) => row.id.equals(id.value))).getSingleOrNull();
    await _store(field, listed: existing?.listed ?? false);
  }

  @override
  Future<void> clear() => _database.transaction(() async {
    await _database.delete(_database.cachedFields).go();
    await _states.clear(SyncScope.fields);
  });

  Future<void> _store(SportsField field, {required bool listed}) => _database
      .into(_database.cachedFields)
      .insertOnConflictUpdate(
        CachedFieldsCompanion.insert(
          id: Value(field.id.value),
          name: field.name,
          city: field.city,
          sport: field.sport.name,
          listed: listed,
          json: jsonEncode(field.toDto().toJson()),
        ),
      );

  SportsField? _field(CachedFieldRow row) {
    try {
      return FieldDto.fromJson(jsonDecode(row.json) as Map<String, Object?>)
          .toDomainOrNull();
    } on FormatException {
      return null;
    }
  }
}

/// Rezervacije prijavljenog korisnika: sve buduće i završene iz poslednjih 30 dana (odluka 3).
final class DriftMyReservationsFeed implements MyReservationsFeed {
  DriftMyReservationsFeed({
    required AppDatabase database,
    required this.repository,
    required this.currentUser,
    DateTime Function()? clock,
  }) : _database = database,
       _clock = clock ?? DateTime.now,
       _states = SyncLog(database);

  static const keepFor = Duration(days: 30);

  final AppDatabase _database;
  final ReservationRepository repository;
  final UserId? Function() currentUser;
  final DateTime Function() _clock;
  final SyncLog _states;

  @override
  Stream<Synced<List<Reservation>>?> watchReservations() => _watching(
    _database,
    {_database.cachedReservations, _database.syncStates},
    () async {
      final user = currentUser();
      if (user == null) return null;
      final refreshedAt = (await _states.read(SyncScope.reservations(user)))
          .refreshedAt;
      if (refreshedAt == null) return null;
      final rows =
          await (_database.select(_database.cachedReservations)
                ..where((row) => row.userId.equals(user.value))
                ..orderBy([
                  (row) => OrderingTerm.asc(row.startTime),
                  (row) => OrderingTerm.asc(row.id),
                ]))
              .get();
      return Synced([
        for (final row in rows) ?_reservation(row),
      ], refreshedAt: refreshedAt);
    },
  );

  @override
  Stream<Reservation?> watchReservation(ReservationId id) =>
      _watching(_database, {_database.cachedReservations}, () async {
        final user = currentUser();
        if (user == null) return null;
        final row =
            await (_database.select(_database.cachedReservations)..where(
                  (row) =>
                      row.id.equals(id.value) & row.userId.equals(user.value),
                ))
                .getSingleOrNull();
        return row == null ? null : _reservation(row);
      });

  @override
  Future<void> refreshReservations() async {
    final user = currentUser() ?? (throw StateError('Nobody is signed in'));
    final scope = SyncScope.reservations(user);
    final List<Reservation> reservations;
    try {
      reservations = await repository.getReservationsByUser(user);
    } on Object catch (error) {
      await _states.failed(scope, error);
      rethrow;
    }
    final oldest = _clock().subtract(keepFor);
    await _database.transaction(() async {
      // Odgovor koji stigne posle odjave (ili prijave drugog korisnika) se ne upisuje.
      if (currentUser() != user) return;
      await (_database.delete(
        _database.cachedReservations,
      )..where((row) => row.userId.equals(user.value))).go();
      for (final reservation in reservations) {
        if (reservation.startTime.isBefore(oldest)) continue;
        await _store(user, reservation);
      }
      await _states.succeeded(scope, _clock());
    });
  }

  /// Zamenjuje rezervaciju koja već postoji (npr. odmah posle otkazivanja bez mreže, pre slanja).
  Future<void> put(Reservation reservation) async {
    final user = currentUser();
    if (user == null) return;
    final exists =
        await (_database.select(_database.cachedReservations)..where(
              (row) =>
                  row.id.equals(reservation.id.value) &
                  row.userId.equals(user.value),
            ))
            .getSingleOrNull();
    if (exists != null) await _store(user, reservation);
  }

  @override
  Future<void> clear() => _database.transaction(() async {
    await _database.delete(_database.cachedReservations).go();
    await _states.clear('reservations:');
  });

  Future<void> _store(UserId user, Reservation reservation) => _database
      .into(_database.cachedReservations)
      .insertOnConflictUpdate(
        CachedReservationsCompanion.insert(
          id: Value(reservation.id.value),
          userId: user.value,
          fieldId: reservation.fieldId.value,
          status: reservationStatusToCode(reservation.status),
          startTime: reservation.startTime,
          json: jsonEncode(reservation.toDto().toJson()),
        ),
      );

  Reservation? _reservation(CachedReservationRow row) {
    try {
      return ReservationDto.fromJson(
        jsonDecode(row.json) as Map<String, Object?>,
      ).toDomainOrNull();
    } on FormatException {
      return null;
    }
  }
}

/// Omiljeni tereni prijavljenog korisnika.
final class DriftFavoritesFeed implements FavoritesFeed {
  DriftFavoritesFeed({
    required AppDatabase database,
    required this.repository,
    required this.currentUser,
    DateTime Function()? clock,
  }) : _database = database,
       _clock = clock ?? DateTime.now,
       _states = SyncLog(database);

  final AppDatabase _database;
  final FavoriteRepository repository;
  final UserId? Function() currentUser;
  final DateTime Function() _clock;
  final SyncLog _states;

  @override
  Stream<Synced<Set<FieldId>>?> watchFavorites() => _watching(
    _database,
    {_database.favoriteFields, _database.syncStates},
    () async {
      final user = currentUser();
      if (user == null) return null;
      final refreshedAt = (await _states.read(SyncScope.favorites(user)))
          .refreshedAt;
      if (refreshedAt == null) return null;
      final rows = await (_database.select(
        _database.favoriteFields,
      )..where((row) => row.userId.equals(user.value))).get();
      return Synced({
        for (final row in rows) FieldId(row.fieldId),
      }, refreshedAt: refreshedAt);
    },
  );

  @override
  Future<void> refreshFavorites() async {
    final user = currentUser() ?? (throw StateError('Nobody is signed in'));
    final scope = SyncScope.favorites(user);
    final Set<FieldId> favorites;
    try {
      favorites = await repository.getFavorites();
    } on Object catch (error) {
      await _states.failed(scope, error);
      rethrow;
    }
    await _database.transaction(() async {
      // Odgovor koji stigne posle odjave (ili prijave drugog korisnika) se ne upisuje.
      if (currentUser() != user) return;
      await (_database.delete(
        _database.favoriteFields,
      )..where((row) => row.userId.equals(user.value))).go();
      for (final id in favorites) {
        await _database
            .into(_database.favoriteFields)
            .insert(
              FavoriteFieldsCompanion.insert(
                userId: user.value,
                fieldId: id.value,
              ),
            );
      }
      await _states.succeeded(scope, _clock());
    });
  }

  /// Menja omiljene odmah, pre slanja (ekran ne čeka server). Server ima poslednju reč: posle slanja
  /// `refreshFavorites` vraća stanje sa servera.
  Future<void> mark(FieldId fieldId, {required bool favorite}) async {
    final user = currentUser();
    if (user == null) return;
    if (favorite) {
      await _database
          .into(_database.favoriteFields)
          .insertOnConflictUpdate(
            FavoriteFieldsCompanion.insert(
              userId: user.value,
              fieldId: fieldId.value,
            ),
          );
    } else {
      await (_database.delete(_database.favoriteFields)..where(
            (row) =>
                row.userId.equals(user.value) &
                row.fieldId.equals(fieldId.value),
          ))
          .go();
    }
  }

  @override
  Future<void> clear() => _database.transaction(() async {
    await _database.delete(_database.favoriteFields).go();
    await _states.clear('favorites:');
  });
}
