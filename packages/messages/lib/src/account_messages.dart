import 'package:contract/contract.dart';

import 'error_messages.dart';
import 'exceptions.dart';

const deletedAccountLabel = 'Obrisan nalog';
const accountDeletedMessage = 'Nalog je obrisan.';
const deletionPasswordRequiredMessage = 'Unesite lozinku.';
const deletionWrongPasswordMessage = 'Pogrešna lozinka. Nalog nije obrisan.';
const deletionNeedsConnectionMessage =
    'Nema veze sa serverom. Brisanje naloga traži vezu, pokušajte ponovo kada se vrati.';

/// Zašto brisanje naloga nije uspelo.
String accountDeletionError(Object error) => switch (error) {
  ServerUnreachableException() => deletionNeedsConnectionMessage,
  ServerRejectedException(error: ErrorDto(code: ErrorCodes.invalidCredentials)) => deletionWrongPasswordMessage,
  _ => describeError(error),
};
