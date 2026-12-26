import 'dart:async';
import 'dart:math';

import 'package:domain/domain.dart';

final class _Cell<T> {
  T? value;
  final _changes = StreamController<void>.broadcast(sync: true);

  void set(T? next) {
    value = next;
    _changes.add(null);
  }

  Stream<T?> watch() => Stream.multi((listener) {
    listener.add(value);
    final changes = _changes.stream.listen((_) => listener.add(value));
    listener.onCancel = changes.cancel;
  });
}

final class InMemoryFieldsFeed implements FieldsFeed {
  InMemoryFieldsFeed({required this.load, this.loadOne, DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final Future<List<SportsField>> Function() load;
  final Future<SportsField?> Function(FieldId id)? loadOne;
  final DateTime Function() _clock;
  final _fields = _Cell<Synced<List<SportsField>>>();
  final _details = _Cell<Map<FieldId, SportsField>>()..value = const {};

  @override
  Stream<Synced<List<SportsField>>?> watchFields() => _fields.watch();

  @override
  Stream<SportsField?> watchField(FieldId id) => Stream.multi((listener) {
    SportsField? find() =>
        _details.value?[id] ?? _fields.value?.value.where((field) => field.id == id).firstOrNull;
    listener.add(find());
    final fields = _fields.watch().skip(1).listen((_) => listener.add(find()));
    final details = _details.watch().skip(1).listen((_) => listener.add(find()));
    listener.onCancel = () async {
      await fields.cancel();
      await details.cancel();
    };
  });

  @override
  Future<void> refreshFields() async => _fields.set(Synced(List.unmodifiable(await load()), refreshedAt: _clock()));

  @override
  Future<void> refreshField(FieldId id) async {
    final field = await (loadOne ?? _fromList)(id);
    if (field == null) return;
    _details.set({...?_details.value, id: field});
  }

  Future<SportsField?> _fromList(FieldId id) async => (await load()).where((field) => field.id == id).firstOrNull;

  @override
  Future<void> clear() async {
    _fields.set(null);
    _details.set(const {});
  }
}

final class InMemoryMyReservationsFeed implements MyReservationsFeed {
  InMemoryMyReservationsFeed({required this.load, DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final Future<List<Reservation>> Function() load;
  final DateTime Function() _clock;
  final _reservations = _Cell<Synced<List<Reservation>>>();

  @override
  Stream<Synced<List<Reservation>>?> watchReservations() => _reservations.watch();

  @override
  Stream<Reservation?> watchReservation(ReservationId id) => _reservations.watch().map(
    (synced) => synced?.value.where((reservation) => reservation.id == id).firstOrNull,
  );

  @override
  Future<void> refreshReservations() async =>
      _reservations.set(Synced(List.unmodifiable(await load()), refreshedAt: _clock()));

  void put(Reservation reservation) {
    final current = _reservations.value;
    if (current == null) return;
    _reservations.set(
      Synced([
        for (final stored in current.value) stored.id == reservation.id ? reservation : stored,
      ], refreshedAt: current.refreshedAt),
    );
  }

  @override
  Future<void> clear() async => _reservations.set(null);
}

final class InMemoryFavoritesFeed implements FavoritesFeed {
  InMemoryFavoritesFeed({required this.load, DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final Future<Set<FieldId>> Function() load;
  final DateTime Function() _clock;
  final _favorites = _Cell<Synced<Set<FieldId>>>();

  @override
  Stream<Synced<Set<FieldId>>?> watchFavorites() => _favorites.watch();

  @override
  Future<void> refreshFavorites() async =>
      _favorites.set(Synced(Set.unmodifiable(await load()), refreshedAt: _clock()));

  void mark(FieldId fieldId, {required bool favorite}) {
    final current = _favorites.value;
    if (current == null) return;
    _favorites.set(
      Synced(
        Set.unmodifiable(favorite ? {...current.value, fieldId} : current.value.difference({fieldId})),
        refreshedAt: current.refreshedAt,
      ),
    );
  }

  @override
  Future<void> clear() async => _favorites.set(null);
}

final class InMemoryOperationQueue implements OperationQueue {
  InMemoryOperationQueue({
    required this.sender,
    required this.currentUser,
    DateTime Function()? clock,
    this.random,
    List<QueuedOperation> stored = const [],
  }) : _clock = clock ?? DateTime.now {
    _queue.set(List.unmodifiable(stored));
  }

  List<QueuedOperation> get stored => _all;

  final OperationSender sender;
  final UserId? Function() currentUser;
  final DateTime Function() _clock;
  final Random? random;
  final _queue = _Cell<List<QueuedOperation>>();
  Future<void>? _sending;
  var _sendAgain = false;

  List<QueuedOperation> get _all => _queue.value ?? const [];

  @override
  Future<QueuedOperation> enqueue(OfflineOperation operation) async {
    final user = currentUser() ?? (throw StateError('Nobody is signed in'));
    final queued = QueuedOperation(
      key: newOperationKey(random),
      userId: user,
      operation: operation,
      createdAt: _clock(),
    );
    _queue.set(List.unmodifiable([..._all, queued]));
    return queued;
  }

  @override
  Stream<List<QueuedOperation>> watchQueue() => _queue.watch().map((all) {
    final user = currentUser();
    return [
      for (final operation in all ?? const <QueuedOperation>[])
        if (operation.userId == user) operation,
    ];
  });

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
    final next = _all.where((operation) => operation.userId == user && operation.isWaiting).firstOrNull;
    if (next == null) return false;
    _replace(next.key, next.tried());
    switch (await sender.send(next.operation, idempotencyKey: next.key)) {
      case Delivered():
        _queue.set(List.unmodifiable(_all.where((operation) => operation.key != next.key)));
        return true;
      case RefusedByServer(:final reason):
        _replace(next.key, next.tried().rejected(OperationRejection(reason: reason, at: _clock())));
        return true;
      case TryLater() || SignInRequired():
        return false;
    }
  }

  void _replace(String key, QueuedOperation operation) => _queue.set(
    List.unmodifiable([for (final stored in _all) stored.key == key ? operation : stored]),
  );

  @override
  Future<void> acknowledge(String key) async => _queue.set(
    List.unmodifiable(_all.where((operation) => !(operation.key == key && operation.isRejected))),
  );

  @override
  Future<void> discardAll(UserId user) async =>
      _queue.set(List.unmodifiable(_all.where((operation) => operation.userId != user)));
}
