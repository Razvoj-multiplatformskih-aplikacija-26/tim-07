import 'package:contract/contract.dart';
import 'package:domain/domain.dart';
import 'package:messages/messages.dart';
import 'package:test/test.dart';

void main() {
  group('nove greške KT3', () {
    test('ocena: lokalno pravilo i odgovor servera daju istu poruku', () {
      for (final error in const <FieldRatingError>[InvalidRating(), RatingNotAllowed(), AlreadyRated()]) {
        final local = describeError(FieldRatingViolation(error));
        expect(local, isNot(genericErrorMessage));
        expect(describeError(ServerRejectedException(ErrorDto(code: _codeOf(error)))), local);
      }
    });

    test('sukob: poruka kaže ko je i šta promenio, bez tehničkog teksta', () {
      final changed = ReservationChangedMeanwhile(
        status: ReservationStatus.confirmed,
        changedBy: UserRole.owner,
        changedAt: DateTime(2026, 12, 3, 14, 5),
      );

      final message = describeError(changed);

      expect(message, 'Vlasnik terena je u međuvremenu potvrdio rezervaciju (03.12. u 14:05). Vaša izmena nije primenjena.');
      expect(
        describeError(
          ServerRejectedException(
            ErrorDto(
              code: ErrorCodes.invalidStatusTransition,
              details: {
                ErrorDetailKeys.status: ReservationStatusCodes.confirmed,
                ErrorDetailKeys.changedBy: RoleCodes.owner,
                ErrorDetailKeys.changedAt: DateTime(2026, 12, 3, 14, 5).toUtc().toIso8601String(),
              },
            ),
          ),
        ),
        message,
      );
    });

    test('sukob bez podataka ostaje stara poruka', () {
      expect(
        errorMessage(const ErrorDto(code: ErrorCodes.invalidStatusTransition)),
        'Trenutni status rezervacije ne dozvoljava ovu radnju.',
      );
    });

    test('ključ: zahtev u toku ima svoju poruku, ponovo upotrebljen ključ je opšta greška', () {
      expect(errorMessage(const ErrorDto(code: ErrorCodes.idempotencyKeyInUse)), contains('Pokušaćemo ponovo'));
      expect(errorMessage(const ErrorDto(code: ErrorCodes.idempotencyKeyReused)), genericErrorMessage);
    });
  });

  group('ishod slanja: nema veze nije isto što i odbijeno', () {
    test('bez veze, greška servera, zahtev u toku, prijava, odbijeno', () {
      expect(sendOutcomeMessage(const TryLater(ServerUnreachableException())), noConnectionToSendMessage);
      expect(
        sendOutcomeMessage(const TryLater(ServerRejectedException(ErrorDto(code: ErrorCodes.internal)))),
        'Greška na serveru. Pokušaćemo ponovo.',
      );
      expect(
        sendOutcomeMessage(const TryLater(ServerRejectedException(ErrorDto(code: ErrorCodes.idempotencyKeyInUse)))),
        'Ista izmena se još šalje. Pokušaćemo ponovo.',
      );
      expect(sendOutcomeMessage(const SignInRequired()), signInToSendMessage);
      expect(
        sendOutcomeMessage(const RefusedByServer(ServerRejectedException(ErrorDto(code: ErrorCodes.alreadyRated)))),
        'Server je odbio: Ovaj termin ste već ocenili.',
      );
      expect(sendOutcomeMessage(const Delivered()), 'Izmena je poslata.');
    });
  });

  group('operacije u redu', () {
    final queued = QueuedOperation(
      key: 'k',
      userId: const UserId(1),
      operation: const RateField(reservationId: ReservationId(7), rating: 4),
      createdAt: DateTime(2026, 12, 3),
    );

    test('čeka, ne uspeva, odbijena', () {
      expect(queuedOperationMessage(queued), waitingToSendMessage);
      expect(queuedOperationMessage(queued.tried()), sendingLaterMessage);
      expect(
        queuedOperationMessage(
          queued.tried().rejected(
            OperationRejection(
              reason: const ServerRejectedException(ErrorDto(code: ErrorCodes.ratingNotAllowed)),
              at: DateTime(2026, 12, 3),
            ),
          ),
        ),
        'Server je odbio: Teren možete oceniti tek posle završenog termina.',
      );
    });

    test('svaka operacija ima naziv', () {
      expect(operationTitle(const AddFavorite(FieldId(1))), 'Dodavanje u omiljene');
      expect(operationTitle(const RemoveFavorite(FieldId(1))), 'Uklanjanje iz omiljenih');
      expect(operationTitle(queued.operation), 'Ocena terena (4/5)');
      expect(
        operationTitle(const CancelOwnReservation(reservationId: ReservationId(1), expectedStatus: ReservationStatus.pending)),
        'Otkazivanje rezervacije',
      );
    });

    test('odbijanje bez razloga i nepoznat razlog nemaju tehnički tekst', () {
      expect(rejectionMessage(OperationRejection(reason: null, at: DateTime(2026))), 'Server je odbio izmenu.');
      expect(
        rejectionMessage(OperationRejection(reason: Exception('SocketException'), at: DateTime(2026))),
        'Server je odbio: $genericErrorMessage',
      );
    });
  });

  group('odjava sa neposlatim izmenama', () {
    test('broj izmena je u pravom padežu', () {
      expect(
        unsentChangesMessage(1),
        'Imate 1 izmenu koja još nije poslata. Biće poslata kada se ponovo prijavite na ovom uređaju.',
      );
      expect(
        unsentChangesMessage(3),
        'Imate 3 izmene koje još nisu poslate. Biće poslate kada se ponovo prijavite na ovom uređaju.',
      );
      expect(unsentChangesMessage(5), startsWith('Imate 5 izmena koje još nisu poslate.'));
      expect(unsentChangesMessage(12), startsWith('Imate 12 izmena koje'));
      expect(unsentChangesMessage(21), startsWith('Imate 21 izmenu koja'));
    });
  });
}

String _codeOf(FieldRatingError error) => switch (error) {
  InvalidRating() => ErrorCodes.invalidRating,
  RatingNotAllowed() => ErrorCodes.ratingNotAllowed,
  AlreadyRated() => ErrorCodes.alreadyRated,
};
