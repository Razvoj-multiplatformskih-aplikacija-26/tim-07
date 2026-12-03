import 'package:contract/contract.dart';
import 'package:domain/domain.dart';

extension FieldRatingMapping on Review {
  FieldRatingDto toFieldRatingDto() => FieldRatingDto(
    id: id.value,
    reservationId: reservationId.value,
    fieldId: reviewedFieldId!.value,
    rating: rating,
    comment: comment,
    createdAt: createdAt,
  );
}

extension FieldRatingDtoMapping on FieldRatingDto {
  Review toDomain({required UserId reviewerId}) => Review(
    id: ReviewId(id),
    reservationId: ReservationId(reservationId),
    reviewerId: reviewerId,
    type: ReviewType.field,
    reviewedFieldId: FieldId(fieldId),
    rating: rating,
    comment: comment,
    createdAt: createdAt,
  );
}
