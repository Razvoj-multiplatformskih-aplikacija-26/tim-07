import 'package:contract/contract.dart';
import 'package:domain/domain.dart';
import 'package:mapping/mapping.dart';

import 'exceptions.dart';

/// Opšta poruka kada kod nije poznat ovoj verziji aplikacije ili je greška
/// neočekivana. Nikad ne sadrži tehnički tekst.
const genericErrorMessage = 'Došlo je do greške. Pokušajte ponovo.';

/// Nema mreže ili server ne radi.
const serverUnreachableMessage = 'Server trenutno nije dostupan.';

/// Prijava je istekla (`token_expired`); aplikacija vraća korisnika na prijavu.
const sessionExpiredMessage = 'Prijava je istekla. Prijavite se ponovo.';

/// Prijava bez e-pošte ili lozinke; server se ne zove.
const credentialsRequiredMessage = 'Unesite e-mail i lozinku.';

/// Korisnik se prijavio u aplikaciju koja nije za njegovu ulogu (T45: `canSignIn`).
String signInNotAllowedMessage(ClientApp app) => switch (app) {
  ClientApp.mobile =>
      'Ova aplikacija je za korisnike. Osoblje se prijavljuje u backoffice.',
  ClientApp.backoffice =>
      'Pristup odbijen.',
};

/// Broj sati sa ispravnim oblikom reči: 1 sat, 2 sata, 5 sati, 21 sat, 11 sati.
String hoursLabel(int hours) {
  final lastTwo = hours.abs() % 100;
  final last = hours.abs() % 10;
  if (last == 1 && lastTwo != 11) return '$hours sat';
  if (last >= 2 && last <= 4 && (lastTwo < 12 || lastTwo > 14)) {
    return '$hours sata';
  }
  return '$hours sati';
}

/// Poruka za korisnika iz koda i podataka greške.
///
/// Jedino mesto gde se tekst pravi: koristi ga i lokalna provera pravila
/// (`validationMessage`) i greška koju pošalje server, pa korisnik vidi istu
/// poruku bez obzira ko je pravilo proverio. Kod koji ova verzija ne poznaje
/// (aplikacija starija od servera) daje [genericErrorMessage], bez izuzetka i
/// bez koda u tekstu.
String errorMessage(ErrorDto error) => switch (error.code) {
  ErrorCodes.invalidTimeRange => 'Kraj termina mora biti posle početka.',
  ErrorCodes.reservationInPast => 'Termin rezervacije mora biti u budućnosti.',
  ErrorCodes.checkInNotAllowed => _checkInMessage(error),
  ErrorCodes.cancellationDeadlineExpired => _cancellationMessage(error),
  ErrorCodes.invalidStatusTransition => _statusChangedMessage(error),
  ErrorCodes.invalidRating => 'Ocena mora biti od 1 do 5, a komentar najviše 1000 znakova.',
  ErrorCodes.ratingNotAllowed => 'Teren možete oceniti tek posle završenog termina.',
  ErrorCodes.alreadyRated => 'Ovaj termin ste već ocenili.',
  ErrorCodes.idempotencyKeyInUse => 'Ista izmena se još šalje. Pokušaćemo ponovo.',
  ErrorCodes.idempotencyKeyReused => genericErrorMessage,
  ErrorCodes.invalidApprovalTransition =>
    'Ova promena odobrenja terena nije moguća.',
  ErrorCodes.invalidDuration => 'Trajanje rezervacije mora biti pozitivno.',
  ErrorCodes.outsideWorkingHours => 'Termin je van radnog vremena terena.',
  ErrorCodes.fieldBlocked => 'Teren je blokiran u izabranom terminu.',
  ErrorCodes.slotTaken => 'Termin se preklapa sa postojećom rezervacijom.',
  ErrorCodes.fieldUnavailable =>
    'Teren trenutno nije dostupan za rezervisanje.',
  ErrorCodes.invalidBlockRange => 'Kraj blokade mora biti posle početka.',
  ErrorCodes.blockInPast => 'Blokada mora da obuhvata budući termin.',
  ErrorCodes.blockOverlapsReservation =>
    'U izabranom periodu već postoji potvrđena rezervacija.',
  ErrorCodes.scheduleConflictsWithReservations => _scheduleConflictMessage(error),
  ErrorCodes.forbidden => 'Nemate pravo na ovu radnju.',
  ErrorCodes.notFound => 'Traženi zapis nije pronađen.',
  ErrorCodes.unauthenticated => 'Prijavite se da biste nastavili.',
  ErrorCodes.invalidToken => 'Prijava nije važeća. Prijavite se ponovo.',
  ErrorCodes.tokenExpired => sessionExpiredMessage,
  ErrorCodes.invalidCredentials => 'Pogrešan e-mail ili lozinka.',
  ErrorCodes.accountDeactivated =>
      'Nalog je deaktiviran. Obratite se administratoru.',
  ErrorCodes.badRequest => 'Uneti podaci nisu ispravni.',
  ErrorCodes.payloadTooLarge => 'Poslati podaci su preveliki.',
  _ => genericErrorMessage,
};

String _statusChangedMessage(ErrorDto error) {
  final status = error.details[ErrorDetailKeys.status];
  if (status is! String) {
    return 'Trenutni status rezervacije ne dozvoljava ovu radnju.';
  }
  final who = switch (error.details[ErrorDetailKeys.changedBy]) {
    RoleCodes.owner => 'Vlasnik terena je',
    RoleCodes.admin => 'Administrator je',
    RoleCodes.user => 'Korisnik je',
    _ => null,
  };
  final what = switch (status) {
    ReservationStatusCodes.confirmed => 'potvrdio',
    ReservationStatusCodes.cancelled => 'otkazao',
    ReservationStatusCodes.completed => 'završio',
    _ => null,
  };
  final at = switch (error.details[ErrorDetailKeys.changedAt]) {
    final String text => DateTime.tryParse(text),
    _ => null,
  };
  final when = at == null ? '' : ' (${dateTimeLabel(at)})';
  if (who == null || what == null) {
    return 'Rezervacija je u međuvremenu promenjena$when. Izmena nije primenjena.';
  }
  return '$who u međuvremenu $what rezervaciju$when. Vaša izmena nije primenjena.';
}

String dateTimeLabel(DateTime instant) {
  final local = instant.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(local.day)}.${two(local.month)}. u ${two(local.hour)}:${two(local.minute)}';
}

String _scheduleConflictMessage(ErrorDto error) {
  final count = error.detailInt(ErrorDetailKeys.count) ?? 0;
  final date = error.details[ErrorDetailKeys.date];
  final time = error.details[ErrorDetailKeys.time];

  final last = count % 10;
  final lastTwo = count % 100;
  final what = count == 1
      ? 'jednu postojeću rezervaciju'
      : (last >= 2 && last <= 4 && (lastTwo < 12 || lastTwo > 14))
      ? '$count postojeće rezervacije'
      : '$count postojećih rezervacija';

  var first = '';
  if (date is String && time is String) {
    final parts = date.split('-');
    if (parts.length == 3) {
      first = ' (najranija: ${parts[2]}.${parts[1]}.${parts[0]}. u $time)';
    }
  }

  return 'Radno vreme nije sačuvano: novo radno vreme ne obuhvata $what$first. '
      'Prvo otkažite ili odbijte te rezervacije, ili zadržite radno vreme koje ih obuhvata.';
}

String _cancellationMessage(ErrorDto error) {
  final hours = error.detailInt(ErrorDetailKeys.hours);
  if (hours == null || hours <= 0) {
    return 'Rok za otkazivanje rezervacije je istekao.';
  }
  return 'Rezervaciju nije moguće otkazati manje od ${hoursLabel(hours)} pre početka.';
}

String _checkInMessage(ErrorDto error) {
  final opens = error.detailInt(ErrorDetailKeys.opensHours);
  final closes = error.detailInt(ErrorDetailKeys.closesHours);
  if (opens == null || closes == null) {
    return 'Dolazak trenutno nije moguće potvrditi.';
  }
  return 'Dolazak je moguće potvrditi od $opens do ${hoursLabel(closes)} pre početka termina.';
}

/// Poruka za pravilo koje je klijent sam proverio (forma, dugme „Otkaži“).
///
/// Prolazi kroz isti [errorMessage] kao greška sa servera.
String validationMessage(ReservationValidationError error) =>
    errorMessage(error.toErrorDto());

/// Poruka za bilo koju grešku koju Bloc uhvati.
///
/// Nikad ne vraća tehnički tekst (`Bad state: …`, `SocketException`, SQL),
/// samo poruku za korisnika.
String describeError(Object error) => switch (error) {
  ReservationRuleViolation(:final error) => validationMessage(error),
  BlockedPeriodRuleViolation(:final error) => errorMessage(error.toErrorDto()),
  ScheduleRuleViolation(error: final ScheduleConflictsWithReservations conflict) =>
    errorMessage(conflict.toErrorDto()),
  FieldRatingViolation(:final error) => errorMessage(error.toErrorDto()),
  ReservationChangedMeanwhile() => errorMessage(failureOf(error)!.error),
  ServerRejectedException(:final error) => errorMessage(error),
  ServerUnreachableException() => serverUnreachableMessage,
  EntityNotFound() => errorMessage(const ErrorDto(code: ErrorCodes.notFound)),
  ApprovalTransitionNotAllowed() => errorMessage(
    const ErrorDto(code: ErrorCodes.invalidApprovalTransition),
  ),
  // Lažni repozitorijumi (demo podaci) bacaju StateError sa gotovom porukom na
  // srpskom, da simulacija greške u aplikaciji ima čitljiv tekst.
  StateError(:final message) => message,
  _ => genericErrorMessage,
};

/// Da li greška znači da je prijava istekla (aplikacija vraća na prijavu).
bool isSessionExpired(Object error) =>
    error is ServerRejectedException &&
    error.error.code == ErrorCodes.tokenExpired;
