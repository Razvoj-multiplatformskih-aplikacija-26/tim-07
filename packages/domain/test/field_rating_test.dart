import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  AppUser user(UserRole role, {int id = 1}) => AppUser(
    id: UserId(id),
    firstName: 'A',
    lastName: 'B',
    email: 'a@b.rs',
    phoneNumber: '060',
    dateOfBirth: DateTime(2000),
    role: role,
    createdAt: DateTime(2026),
  );

  Reservation reservation(ReservationStatus status) => Reservation(
    id: const ReservationId(1),
    fieldId: const FieldId(1),
    userId: const UserId(1),
    startTime: DateTime(2026, 11, 20, 18),
    endTime: DateTime(2026, 11, 20, 19),
    totalPrice: 3000,
    status: status,
    createdAt: DateTime(2026, 11, 18),
  );

  FieldRatingError? rate(ReservationStatus status, {int rating = 4, String? comment, bool alreadyRated = false}) =>
      validateFieldRating(
        reservation: reservation(status),
        rating: rating,
        comment: comment,
        alreadyRated: alreadyRated,
      );

  test('ocenjuje se završena rezervacija, ocenom od 1 do 5', () {
    expect(rate(ReservationStatus.completed, rating: 1), isNull);
    expect(rate(ReservationStatus.completed, rating: 5, comment: 'Dobro'), isNull);
    expect(rate(ReservationStatus.completed, rating: 0), isA<InvalidRating>());
    expect(rate(ReservationStatus.completed, rating: 6), isA<InvalidRating>());
  });

  test('komentar ima najviše 1000 znakova', () {
    expect(rate(ReservationStatus.completed, comment: 'a' * maxRatingCommentLength), isNull);
    expect(rate(ReservationStatus.completed, comment: 'a' * (maxRatingCommentLength + 1)), isA<InvalidRating>());
  });

  test('rezervacija koja nije završena ne može da se oceni', () {
    for (final status in [ReservationStatus.pending, ReservationStatus.confirmed, ReservationStatus.cancelled]) {
      expect(rate(status), isA<RatingNotAllowed>(), reason: status.name);
    }
  });

  test('ista rezervacija se ocenjuje samo jednom', () {
    expect(rate(ReservationStatus.completed, alreadyRated: true), isA<AlreadyRated>());
  });

  test('ocenjuje samo korisnik koji je igrao', () {
    final played = reservation(ReservationStatus.completed);
    expect(canRateField(user(UserRole.user), played), isTrue);
    expect(canRateField(user(UserRole.user, id: 2), played), isFalse);
    expect(canRateField(user(UserRole.owner), played), isFalse);
    expect(canRateField(user(UserRole.admin), played), isFalse);
  });
}
