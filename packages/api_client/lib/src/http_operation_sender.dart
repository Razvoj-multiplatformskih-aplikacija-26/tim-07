import 'package:contract/contract.dart';
import 'package:domain/domain.dart';
import 'package:mapping/mapping.dart';
import 'package:messages/messages.dart';

import 'api_client.dart';

final class HttpOperationSender implements OperationSender {
  HttpOperationSender(this._api);

  final ApiClient _api;

  @override
  Future<SendOutcome> send(OfflineOperation operation, {required String idempotencyKey}) async {
    final headers = {ApiHeaders.idempotencyKey: idempotencyKey};
    try {
      switch (operation) {
        case AddFavorite(:final fieldId):
          await _api.put(ApiPaths.favorite(fieldId.value), headers: headers);
        case RemoveFavorite(:final fieldId):
          await _api.delete(ApiPaths.favorite(fieldId.value), headers: headers);
        case RateField(:final reservationId, :final rating, :final comment):
          await _api.post(
            ApiPaths.reservationRating(reservationId.value),
            body: RateFieldRequestDto(rating: rating, comment: comment).toJson(),
            headers: headers,
          );
        case CancelOwnReservation(:final reservationId, :final expectedStatus):
          await _api.post(
            ApiPaths.cancelReservation(reservationId.value),
            body: ReservationReasonRequestDto(expectedStatus: reservationStatusToCode(expectedStatus)).toJson(),
            headers: headers,
          );
      }
      return const Delivered();
    } on ServerUnreachableException catch (error) {
      return TryLater(error);
    } on ServerRejectedException catch (error) {
      return outcomeOfRejection(error);
    }
  }
}

SendOutcome outcomeOfRejection(ServerRejectedException rejection) {
  final status = httpStatusFor(rejection.error.code);
  if (status == 401 || rejection.error.code == ErrorCodes.accountDeactivated) return const SignInRequired();
  if (status >= 500 || rejection.error.code == ErrorCodes.idempotencyKeyInUse) return TryLater(rejection);
  return RefusedByServer(rejection);
}
