import '../enums.dart';
import '../ids.dart';

sealed class OfflineOperation {
  const OfflineOperation();
}

final class AddFavorite extends OfflineOperation {
  final FieldId fieldId;

  const AddFavorite(this.fieldId);

  @override
  bool operator ==(Object other) => other is AddFavorite && other.fieldId == fieldId;

  @override
  int get hashCode => Object.hash(AddFavorite, fieldId);
}

final class RemoveFavorite extends OfflineOperation {
  final FieldId fieldId;

  const RemoveFavorite(this.fieldId);

  @override
  bool operator ==(Object other) => other is RemoveFavorite && other.fieldId == fieldId;

  @override
  int get hashCode => Object.hash(RemoveFavorite, fieldId);
}

final class RateField extends OfflineOperation {
  final ReservationId reservationId;
  final int rating;
  final String? comment;

  const RateField({required this.reservationId, required this.rating, this.comment});

  @override
  bool operator ==(Object other) =>
      other is RateField && other.reservationId == reservationId && other.rating == rating && other.comment == comment;

  @override
  int get hashCode => Object.hash(RateField, reservationId, rating, comment);
}

final class CancelOwnReservation extends OfflineOperation {
  final ReservationId reservationId;
  final ReservationStatus expectedStatus;

  const CancelOwnReservation({required this.reservationId, required this.expectedStatus});

  @override
  bool operator ==(Object other) =>
      other is CancelOwnReservation && other.reservationId == reservationId && other.expectedStatus == expectedStatus;

  @override
  int get hashCode => Object.hash(CancelOwnReservation, reservationId, expectedStatus);
}

final class OperationRejection {
  final Object? reason;
  final DateTime at;

  const OperationRejection({required this.reason, required this.at});
}

final class QueuedOperation {
  final String key;
  final UserId userId;
  final OfflineOperation operation;
  final DateTime createdAt;
  final int attempts;
  final OperationRejection? rejection;

  const QueuedOperation({
    required this.key,
    required this.userId,
    required this.operation,
    required this.createdAt,
    this.attempts = 0,
    this.rejection,
  });

  bool get isWaiting => rejection == null;

  bool get isRejected => rejection != null;

  QueuedOperation tried() => QueuedOperation(
    key: key,
    userId: userId,
    operation: operation,
    createdAt: createdAt,
    attempts: attempts + 1,
    rejection: rejection,
  );

  QueuedOperation rejected(OperationRejection rejection) => QueuedOperation(
    key: key,
    userId: userId,
    operation: operation,
    createdAt: createdAt,
    attempts: attempts,
    rejection: rejection,
  );
}
