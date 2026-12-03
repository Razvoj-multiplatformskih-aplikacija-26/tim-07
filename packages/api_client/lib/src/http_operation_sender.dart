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
    final (method, path, body) = switch (operation) {
      AddFavorite(:final fieldId) => ('PUT', ApiPaths.favorite(fieldId.value), null),
      RemoveFavorite(:final fieldId) => ('DELETE', ApiPaths.favorite(fieldId.value), null),
      RateField(:final reservationId, :final rating, :final comment) => (
        'POST',
        ApiPaths.reservationRating(reservationId.value),
        RateFieldRequestDto(rating: rating, comment: comment).toJson(),
      ),
      CancelOwnReservation(:final reservationId, :final expectedStatus) => (
        'POST',
        ApiPaths.cancelReservation(reservationId.value),
        ReservationReasonRequestDto(expectedStatus: reservationStatusToCode(expectedStatus)).toJson(),
      ),
    };
    try {
      final answer = await _api.once(method, path, idempotencyKey: idempotencyKey, body: body);
      return Delivered(replayed: answer.replayed);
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
