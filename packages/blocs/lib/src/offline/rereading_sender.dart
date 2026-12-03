import 'package:domain/domain.dart';

final class RereadingSender implements OperationSender {
  RereadingSender({
    required this.inner,
    required this.fields,
    required this.reservations,
    required this.favorites,
  });

  final OperationSender inner;
  final FieldsFeed fields;
  final MyReservationsFeed reservations;
  final FavoritesFeed favorites;

  @override
  Future<SendOutcome> send(OfflineOperation operation, {required String idempotencyKey}) async {
    final outcome = await inner.send(operation, idempotencyKey: idempotencyKey);
    if (outcome case Delivered(replayed: true)) await reread(operation);
    return outcome;
  }

  Future<void> reread(OfflineOperation operation) async {
    try {
      switch (operation) {
        case AddFavorite() || RemoveFavorite():
          await favorites.refreshFavorites();
        case RateField():
          await reservations.refreshReservations();
          await fields.refreshFields();
        case CancelOwnReservation():
          await reservations.refreshReservations();
      }
    } on Object {
      return;
    }
  }
}
