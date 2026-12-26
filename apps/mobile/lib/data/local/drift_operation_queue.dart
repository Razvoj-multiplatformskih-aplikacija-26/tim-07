import 'dart:async';
import 'dart:math';

import 'package:domain/domain.dart';
import 'package:drift/drift.dart';

import 'app_database.dart';
import 'operation_codec.dart';

/// Trajni red operacija u lokalnoj bazi (T84). Isto ponašanje kao `InMemoryOperationQueue`, ali red
/// preživljava gašenje aplikacije i posle pokretanja šalje ono što je ostalo, sa istim ključem.
///
/// - Ključ (UUID v4) nastaje jednom, pri upisu u red, i ne menja se između pokušaja.
/// - Šalje se jedna po jedna operacija, redom nastanka, i samo operacije prijavljenog korisnika.
/// - Odbijena operacija ostaje u bazi kao odbijena, dok je korisnik ne potvrdi (`acknowledge`).
/// - Operacija se nikad ne briše tiho: ni pri odjavi, ni kada prijava istekne. Izuzetak je brisanje naloga
///   (`discardAll`): taj korisnik ne može da se vrati, pa izmena nema kome da se pošalje.
final class DriftOperationQueue implements OperationQueue {
  DriftOperationQueue({
    required this._database,
    required this.sender,
    required this.currentUser,
    DateTime Function()? clock,
    this.random,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase _database;
  final OperationSender sender;
  final UserId? Function() currentUser;
  final DateTime Function() _clock;
  final Random? random;
  Future<void>? _sending;
  var _sendAgain = false;

  $QueuedOperationsTable get _rows => _database.queuedOperations;

  @override
  Future<QueuedOperation> enqueue(OfflineOperation operation) async {
    final user = currentUser() ?? (throw StateError('Nobody is signed in'));
    final key = newOperationKey(random);
    final createdAt = _clock();
    final encoded = encodeOperation(operation);
    await _database
        .into(_rows)
        .insert(
          QueuedOperationsCompanion.insert(
            key: key,
            userId: user.value,
            kind: encoded.kind,
            payload: encoded.payload,
            createdAt: createdAt,
          ),
        );
    return QueuedOperation(
      key: key,
      userId: user,
      operation: operation,
      createdAt: createdAt,
    );
  }

  @override
  Stream<List<QueuedOperation>> watchQueue() {
    final query = _database.select(_rows)
      ..orderBy([(row) => OrderingTerm.asc(row.seq)]);
    return query.watch().map((rows) {
      final user = currentUser();
      return [
        for (final row in rows)
          if (row.userId == user?.value) ?_read(row),
      ];
    });
  }

  @override
  Future<void> send() {
    _sendAgain = _sending != null;
    return _sending ??= _sendAll().whenComplete(() => _sending = null);
  }

  Future<void> _sendAll() async {
    do {
      _sendAgain = false;
      while (await _sendNext()) {}
    } while (_sendAgain);
  }

  Future<bool> _sendNext() async {
    final user = currentUser();
    if (user == null) return false;
    final waiting = _database.select(_rows)
      ..where((row) => row.userId.equals(user.value) & row.rejectedAt.isNull())
      ..orderBy([(row) => OrderingTerm.asc(row.seq)]);
    // Red koji ova verzija ne razume ostaje u bazi, ali ne zaustavlja ostale.
    final next = (await waiting.get()).map(_read).nonNulls.firstOrNull;
    if (next == null) return false;
    await (_database.update(_rows)..where((row) => row.key.equals(next.key)))
        .write(QueuedOperationsCompanion(attempts: Value(next.attempts + 1)));
    switch (await sender.send(next.operation, idempotencyKey: next.key)) {
      case Delivered():
        await (_database.delete(
          _rows,
        )..where((row) => row.key.equals(next.key))).go();
        return true;
      case RefusedByServer(:final reason):
        await (_database.update(
          _rows,
        )..where((row) => row.key.equals(next.key))).write(
          QueuedOperationsCompanion(
            rejectedAt: Value(_clock()),
            rejection: Value(encodeRejection(reason)),
          ),
        );
        return true;
      case TryLater() || SignInRequired():
        return false;
    }
  }

  @override
  Future<void> acknowledge(String key) => (_database.delete(
    _rows,
  )..where((row) => row.key.equals(key) & row.rejectedAt.isNotNull())).go();

  @override
  Future<void> discardAll(UserId user) => (_database.delete(
    _rows,
  )..where((row) => row.userId.equals(user.value))).go();

  QueuedOperation? _read(QueuedOperationRow row) {
    final OfflineOperation operation;
    try {
      operation = decodeOperation(row.kind, row.payload);
    } on FormatException {
      return null;
    }
    final rejectedAt = row.rejectedAt;
    return QueuedOperation(
      key: row.key,
      userId: UserId(row.userId),
      operation: operation,
      createdAt: row.createdAt,
      attempts: row.attempts,
      rejection: rejectedAt == null
          ? null
          : OperationRejection(
              reason: _readReason(row.rejection),
              at: rejectedAt,
            ),
    );
  }

  /// Oštećen razlog ne sme da sruši čitanje celog reda: operacija ostaje odbijena, bez razloga ("Server je odbio
  /// izmenu."), i korisnik je i dalje vidi i može da je potvrdi.
  static Object? _readReason(String? stored) {
    try {
      return decodeRejection(stored);
    } on FormatException {
      return null;
    }
  }
}
