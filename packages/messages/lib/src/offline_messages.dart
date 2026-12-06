import 'package:contract/contract.dart';
import 'package:domain/domain.dart';

import 'error_messages.dart';
import 'exceptions.dart';

const waitingToSendMessage = 'Čeka slanje.';
const sendingLaterMessage = 'Još nije poslato. Pokušaćemo ponovo.';
const noConnectionToSendMessage = 'Nema veze sa serverom. Biće poslato kada se veza vrati.';
const signInToSendMessage = 'Prijavite se ponovo da bi izmene bile poslate.';
const locationDeniedMessage = 'Lokacija nije dozvoljena, tereni nisu poređani po udaljenosti.';
const locationUnavailableMessage = 'Lokacija nije dostupna na ovom uređaju.';
const newReservationNeedsConnectionMessage = 'Nova rezervacija traži vezu sa serverom.';

const noServerConnectionMessage = 'Nema veze sa serverom';
const noServerConnectionHint = 'Izmene sada ne mogu da se pošalju. Proveravamo vezu i javićemo kada se vrati.';
const noRejectedChangesMessage = 'Nema izmena koje server nije prihvatio.';

String notAppliedMessage(int count) => switch (count) {
  1 => '1 izmena nije primenjena',
  _ => '$count izmena nije primenjeno',
};

String operationTitle(OfflineOperation operation) => switch (operation) {
  AddFavorite() => 'Dodavanje u omiljene',
  RemoveFavorite() => 'Uklanjanje iz omiljenih',
  RateField(:final rating) => 'Ocena terena ($rating/5)',
  CancelOwnReservation() => 'Otkazivanje rezervacije',
};

String rejectionMessage(OperationRejection rejection) => switch (rejection.reason) {
  final Object reason => 'Server je odbio: ${describeError(reason)}',
  null => 'Server je odbio izmenu.',
};

String queuedOperationMessage(QueuedOperation operation) {
  if (operation.rejection case final rejection?) return rejectionMessage(rejection);
  return operation.attempts == 0 ? waitingToSendMessage : sendingLaterMessage;
}

String sendOutcomeMessage(SendOutcome outcome) => switch (outcome) {
  Delivered() => 'Izmena je poslata.',
  RefusedByServer(:final reason) => reason == null
      ? 'Server je odbio izmenu.'
      : 'Server je odbio: ${describeError(reason)}',
  TryLater(reason: ServerRejectedException(:final error)) when error.code == ErrorCodes.idempotencyKeyInUse =>
    errorMessage(error),
  TryLater(reason: ServerRejectedException()) => 'Greška na serveru. Pokušaćemo ponovo.',
  TryLater(reason: ServerUnreachableException()) => noConnectionToSendMessage,
  TryLater() => sendingLaterMessage,
  SignInRequired() => signInToSendMessage,
};
