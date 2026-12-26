import 'package:domain/domain.dart';
import 'package:messages/messages.dart';

String paymentLabel(PaymentStatus status) {
  return switch (status) {
    PaymentStatus.unpaid => 'Nije plaćeno',
    PaymentStatus.paid => 'Plaćeno',
  };
}

String actionLabel(ReservationStatus from, ReservationStatus to) {
  return switch (to) {
    ReservationStatus.confirmed => 'Potvrdi',
    ReservationStatus.cancelled =>
      from == ReservationStatus.pending ? 'Odbij' : 'Otkaži',
    ReservationStatus.completed => 'Završi',
    ReservationStatus.pending => 'Vrati na čekanje',
  };
}

String formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes % 60;

  if (hours == 0) {
    return '$minutes min';
  }

  return minutes == 0 ? '$hours h' : '$hours h $minutes min';
}

String formatDateTime(DateTime time) =>
    '${formatDate(time)} ${formatClock(time)}';

/// „20.11.2026. 10:00 - 12:00“ za isti dan, inače oba datuma.
String formatDateTimeRange(DateTime start, DateTime end) {
  final sameDay = start.year == end.year &&
      start.month == end.month &&
      start.day == end.day;

  return sameDay
      ? '${formatDate(start)} ${formatTimeRange(start, end)}'
      : '${formatDateTime(start)} - ${formatDateTime(end)}';
}

/// „Pet“ za petak, na srpskom.
String weekdayShort(DateTime date) =>
    const ['Pon', 'Uto', 'Sre', 'Čet', 'Pet', 'Sub', 'Ned'][date.weekday - 1];

/// „Petak“ za petak, na srpskom.
String weekdayLong(DateTime date) => const [
      'Ponedeljak',
      'Utorak',
      'Sreda',
      'Četvrtak',
      'Petak',
      'Subota',
      'Nedelja',
    ][date.weekday - 1];

/// „20.11.“
String formatDayMonth(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}.'
    '${date.month.toString().padLeft(2, '0')}.';

String roleLabel(UserRole role) {
  return switch (role) {
    UserRole.user => 'Korisnik',
    UserRole.owner => 'Vlasnik',
    UserRole.admin => 'Administrator',
  };
}
