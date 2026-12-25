/// Adrese servera na jednom mestu: koriste ih i klijenti i server.
abstract final class ApiPaths {
  static const health = '/health';

  // Prijava.
  static const login = '/auth/login';
  static const me = '/auth/me';
  static const accountDeletion = '/auth/me/deletion';

  // Javni katalog (bez prijave, odluka 8).
  static const fields = '/fields';
  static const sports = '/sports';

  static String field(int id) => '$fields/$id';

  static String availability(int fieldId) => '${field(fieldId)}/availability';

  // Radno vreme i blokirani periodi terena.
  static String schedule(int fieldId) => '${field(fieldId)}/schedule';

  static String blockedPeriods(int fieldId) =>
      '${field(fieldId)}/blocked-periods';

  /// Jedna blokada terena (brisanje).
  static String blockedPeriod(int fieldId, int id) =>
      '${blockedPeriods(fieldId)}/$id';

  /// Administrator odobrava ili odbija objavljivanje terena.
  static String fieldReview(int fieldId) => '${field(fieldId)}/review';

  /// Tereni koji čekaju odobrenje (samo administrator).
  static const fieldsAwaitingApproval = '/fields/awaiting-approval';

  // Rezervacije (traže prijavu).
  static const reservations = '/reservations';

  static String reservation(int id) => '$reservations/$id';

  static String confirmReservation(int id) => '${reservation(id)}/confirm';

  static String rejectReservation(int id) => '${reservation(id)}/reject';

  static String cancelReservation(int id) => '${reservation(id)}/cancel';

  static String checkInReservation(int id) => '${reservation(id)}/check-in';

  static String reservationRating(int id) => '${reservation(id)}/rating';

  static const favorites = '/favorites';

  static String favorite(int fieldId) => '$favorites/$fieldId';

  // Statistika i nalozi.
  static const stats = '/stats/occupancy';
  static const users = '/users';
  static String user(int id) => '/users/$id';
}

/// Imena parametara upita.
abstract final class ApiQuery {
  static const limit = 'limit';
  static const offset = 'offset';
  static const sport = 'sport';
  static const city = 'city';
  static const search = 'search';
  static const date = 'date';
  static const status = 'status';
  static const fieldId = 'fieldId';
  static const from = 'from';
  static const to = 'to';
  static const period = 'period';
  static const day = 'day';
  static const role = 'role';

  /// Sortiranje liste rezervacija: `sort` je jedan od `ReservationSortCodes`, a
  /// `order` jedan od `SortOrderCodes`.
  static const sort = 'sort';
  static const order = 'order';
}

/// Straničenje (odluka 6): podrazumevano 20, najviše 100.
abstract final class ApiPaging {
  static const defaultLimit = 20;
  static const maxLimit = 100;
}

abstract final class ApiHeaders {
  static const authorization = 'authorization';
  static const idempotencyKey = 'Idempotency-Key';
  static const idempotentReplayed = 'Idempotent-Replayed';

  static String bearer(String token) => 'Bearer $token';
}
