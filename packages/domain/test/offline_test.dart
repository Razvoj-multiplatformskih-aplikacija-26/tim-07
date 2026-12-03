import 'dart:math';

import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  test('ključ operacije je UUID v4 i svaki je nov', () {
    final key = newOperationKey();
    expect(key, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    expect({for (var i = 0; i < 100; i++) newOperationKey()}, hasLength(100));
    expect(newOperationKey(Random(7)), newOperationKey(Random(7)));
  });

  test('operacije su jednake kada nose iste podatke', () {
    expect(const AddFavorite(FieldId(1)), const AddFavorite(FieldId(1)));
    expect(const AddFavorite(FieldId(1)), isNot(const RemoveFavorite(FieldId(1))));
    expect(
      const RateField(reservationId: ReservationId(2), rating: 5),
      const RateField(reservationId: ReservationId(2), rating: 5),
    );
    expect(
      const CancelOwnReservation(reservationId: ReservationId(3), expectedStatus: ReservationStatus.pending),
      isNot(const CancelOwnReservation(reservationId: ReservationId(3), expectedStatus: ReservationStatus.confirmed)),
    );
  });

  test('operacija u redu broji pokušaje i pamti odbijanje', () {
    final queued = QueuedOperation(
      key: 'k',
      userId: const UserId(1),
      operation: const AddFavorite(FieldId(1)),
      createdAt: DateTime(2026, 12, 3),
    );
    final rejected = queued.tried().tried().rejected(OperationRejection(reason: 'x', at: DateTime(2026, 12, 4)));

    expect((queued.isWaiting, queued.attempts), (true, 0));
    expect((rejected.isRejected, rejected.attempts, rejected.key), (true, 2, 'k'));
  });
}
