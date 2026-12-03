import 'json.dart';

final class RateFieldRequestDto {
  final int rating;
  final String? comment;

  const RateFieldRequestDto({required this.rating, this.comment});

  Map<String, Object?> toJson() => {'rating': rating, 'comment': ?comment};

  factory RateFieldRequestDto.fromJson(Map<String, Object?> json) => RateFieldRequestDto(
    rating: jsonInt(json, 'rating'),
    comment: jsonOptionalString(json, 'comment'),
  );
}

final class FieldRatingDto {
  final int id;
  final int reservationId;
  final int fieldId;
  final int rating;
  final String? comment;
  final DateTime createdAt;

  const FieldRatingDto({
    required this.id,
    required this.reservationId,
    required this.fieldId,
    required this.rating,
    this.comment,
    required this.createdAt,
  });

  Map<String, Object?> toJson() => {
    'id': id,
    'reservationId': reservationId,
    'fieldId': fieldId,
    'rating': rating,
    'comment': ?comment,
    'createdAt': instantToJson(createdAt),
  };

  factory FieldRatingDto.fromJson(Map<String, Object?> json) => FieldRatingDto(
    id: jsonInt(json, 'id'),
    reservationId: jsonInt(json, 'reservationId'),
    fieldId: jsonInt(json, 'fieldId'),
    rating: jsonInt(json, 'rating'),
    comment: jsonOptionalString(json, 'comment'),
    createdAt: jsonInstant(json, 'createdAt'),
  );
}
