import '../enums.dart';
import '../models/app_user.dart';
import '../models/reservation.dart';

const minFieldRating = 1;
const maxFieldRating = 5;
const maxRatingCommentLength = 1000;

sealed class FieldRatingError {
  const FieldRatingError();

  String get message;
}

final class InvalidRating extends FieldRatingError {
  const InvalidRating();

  @override
  String get message => 'Ocena mora biti od $minFieldRating do $maxFieldRating, a komentar do $maxRatingCommentLength znakova.';
}

final class RatingNotAllowed extends FieldRatingError {
  const RatingNotAllowed();

  @override
  String get message => 'Teren može da se oceni tek posle završene rezervacije.';
}

final class AlreadyRated extends FieldRatingError {
  const AlreadyRated();

  @override
  String get message => 'Teren je već ocenjen za ovu rezervaciju.';
}

final class FieldRatingViolation implements Exception {
  final FieldRatingError error;

  const FieldRatingViolation(this.error);

  @override
  String toString() => error.message;
}

bool canRateField(AppUser user, Reservation reservation) =>
    user.role == UserRole.user && reservation.userId == user.id;

FieldRatingError? validateFieldRating({
  required Reservation reservation,
  required int rating,
  String? comment,
  required bool alreadyRated,
}) {
  if (rating < minFieldRating || rating > maxFieldRating) return const InvalidRating();
  if (comment != null && comment.length > maxRatingCommentLength) return const InvalidRating();
  if (reservation.status != ReservationStatus.completed) return const RatingNotAllowed();
  if (alreadyRated) return const AlreadyRated();
  return null;
}
