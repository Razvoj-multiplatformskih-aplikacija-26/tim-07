import '../enums.dart';

enum StatusChangeOutcome { apply, sameIntent, conflict }

StatusChangeOutcome decideStatusChange({
  required ReservationStatus current,
  required ReservationStatus expected,
  required ReservationStatus to,
}) {
  if (current == to) return StatusChangeOutcome.sameIntent;
  if (current != expected) return StatusChangeOutcome.conflict;
  return StatusChangeOutcome.apply;
}

final class ReservationChangedMeanwhile implements Exception {
  final ReservationStatus status;
  final UserRole? changedBy;
  final DateTime? changedAt;

  const ReservationChangedMeanwhile({required this.status, this.changedBy, this.changedAt});

  @override
  String toString() => 'Rezervacija je u međuvremenu promenjena (${status.name}).';
}
