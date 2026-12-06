import 'package:contract/contract.dart';
import 'package:domain/domain.dart';
import 'package:mapping/mapping.dart';

import 'api_client.dart';

/// Omiljeni tereni prijavljenog korisnika preko HTTP-a. Server vraća samo
/// omiljene tog korisnika; tuđe ne može da pročita ni da izmeni.
final class HttpFavoriteRepository implements FavoriteRepository {
  const HttpFavoriteRepository(this._api);

  final ApiClient _api;

  @override
  Future<Set<FieldId>> getFavorites() async {
    final json = await _api.get(ApiPaths.favorites);
    return readBody(json, (o) => FavoritesDto.fromJson(o).toDomain());
  }

  @override
  Future<void> addFavorite(FieldId id) async {
    await _api.put(ApiPaths.favorite(id.value));
  }

  @override
  Future<void> removeFavorite(FieldId id) async {
    await _api.delete(ApiPaths.favorite(id.value));
  }
}
