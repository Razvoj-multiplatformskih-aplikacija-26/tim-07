import 'package:contract/contract.dart';
import 'package:domain/domain.dart';
import 'package:drift/drift.dart';
import 'package:messages/messages.dart';

import 'app_database.dart';

/// Imena ekrana u tabeli `sync_states`. Ono što pripada korisniku nosi njegovu oznaku, pa odjava jednog
/// i prijava drugog korisnika ne mešaju stanja.
abstract final class SyncScope {
  static const fields = 'fields';

  static String reservations(UserId user) => 'reservations:${user.value}';

  static String favorites(UserId user) => 'favorites:${user.value}';
}

/// Kada je ekran poslednji put uspešno osvežen i zašto poslednje osvežavanje nije uspelo.
final class SyncStatus {
  const SyncStatus({this.refreshedAt, this.failure});

  /// `null` dok ekran nikad nije osvežen.
  final DateTime? refreshedAt;

  /// Greška poslednjeg osvežavanja ([ServerUnreachableException] ili [ServerRejectedException]), ili `null`
  /// kada je poslednje osvežavanje uspelo. Podaci na ekranu ostaju i kada greška postoji.
  final Object? failure;
}

/// Zapis i čitanje stanja sinhronizacije iz lokalne baze.
final class SyncLog {
  const SyncLog(this._database);

  final AppDatabase _database;

  Future<void> succeeded(String scope, DateTime at) => _database
      .into(_database.syncStates)
      .insertOnConflictUpdate(
        SyncStatesCompanion.insert(
          scope: scope,
          refreshedAt: Value(at),
          failure: const Value(null),
        ),
      );

  /// Vreme poslednjeg uspešnog osvežavanja se ne dira.
  Future<void> failed(String scope, Object error) => _database
      .into(_database.syncStates)
      .insertOnConflictUpdate(
        SyncStatesCompanion.insert(
          scope: scope,
          failure: Value(_encode(error)),
        ),
      );

  Future<SyncStatus> read(String scope) async {
    final row = await (_database.select(
      _database.syncStates,
    )..where((state) => state.scope.equals(scope))).getSingleOrNull();
    return row == null
        ? const SyncStatus()
        : SyncStatus(
            refreshedAt: row.refreshedAt,
            failure: _decode(row.failure),
          );
  }

  Stream<SyncStatus> watch(String scope) => _database
      .customSelect('SELECT 1', readsFrom: {_database.syncStates})
      .watch()
      .asyncMap((_) => read(scope));

  Future<void> clear(String scopePrefix) => (_database.delete(
    _database.syncStates,
  )..where((state) => state.scope.like('$scopePrefix%'))).go();

  static const _unreachable = 'unreachable';
  static const _unknown = 'unknown';

  static String _encode(Object error) => switch (error) {
    ServerUnreachableException() => _unreachable,
    ServerRejectedException(:final error) => error.code,
    _ => _unknown,
  };

  static Object? _decode(String? stored) => switch (stored) {
    null => null,
    _unreachable => const ServerUnreachableException(),
    _unknown => const ServerRejectedException(
      ErrorDto(code: ErrorCodes.internal),
    ),
    final code => ServerRejectedException(ErrorDto(code: code)),
  };
}
