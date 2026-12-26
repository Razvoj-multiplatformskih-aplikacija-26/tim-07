import '../ids.dart';
import '../models/reservation.dart';
import '../models/sports_field.dart';
import 'offline_operation.dart';
import 'synced.dart';

abstract interface class FieldsFeed {
  Stream<Synced<List<SportsField>>?> watchFields();

  Stream<SportsField?> watchField(FieldId id);

  Future<void> refreshFields();

  Future<void> refreshField(FieldId id);

  Future<void> clear();
}

abstract interface class MyReservationsFeed {
  Stream<Synced<List<Reservation>>?> watchReservations();

  Stream<Reservation?> watchReservation(ReservationId id);

  Future<void> refreshReservations();

  Future<void> clear();
}

abstract interface class FavoritesFeed {
  Stream<Synced<Set<FieldId>>?> watchFavorites();

  Future<void> refreshFavorites();

  Future<void> clear();
}

abstract interface class OperationQueue {
  Future<QueuedOperation> enqueue(OfflineOperation operation);

  Stream<List<QueuedOperation>> watchQueue();

  Future<void> send();

  Future<void> acknowledge(String key);

  /// Briše sve operacije korisnika, i neposlate. Samo posle brisanja naloga.
  Future<void> discardAll(UserId user);
}

sealed class SendOutcome {
  const SendOutcome();
}

final class Delivered extends SendOutcome {
  final bool replayed;

  const Delivered({this.replayed = false});
}

final class RefusedByServer extends SendOutcome {
  final Object? reason;

  const RefusedByServer(this.reason);
}

final class TryLater extends SendOutcome {
  final Object? reason;

  const TryLater(this.reason);
}

final class SignInRequired extends SendOutcome {
  const SignInRequired();
}

abstract interface class OperationSender {
  Future<SendOutcome> send(OfflineOperation operation, {required String idempotencyKey});
}
