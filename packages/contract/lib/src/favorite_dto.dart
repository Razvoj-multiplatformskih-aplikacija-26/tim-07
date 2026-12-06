import 'json.dart';

/// Omiljeni tereni prijavljenog korisnika (`GET /favorites`): samo oznake terena,
/// jer podatke o terenu klijent već ima iz kataloga.
final class FavoritesDto {
  final List<int> fieldIds;

  const FavoritesDto({required this.fieldIds});

  Map<String, Object?> toJson() => {'fieldIds': fieldIds};

  factory FavoritesDto.fromJson(Map<String, Object?> json) =>
      FavoritesDto(fieldIds: jsonInts(json, 'fieldIds'));
}
