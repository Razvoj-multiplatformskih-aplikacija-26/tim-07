import 'package:contract/contract.dart';
import 'package:domain/domain.dart';

extension FavoritesMapping on Iterable<FieldId> {
  /// Oznake idu poređane, da isti skup uvek daje isti odgovor.
  FavoritesDto toFavoritesDto() =>
      FavoritesDto(fieldIds: [for (final id in this) id.value]..sort());
}

extension FavoritesDtoMapping on FavoritesDto {
  Set<FieldId> toDomain() => {for (final id in fieldIds) FieldId(id)};
}
