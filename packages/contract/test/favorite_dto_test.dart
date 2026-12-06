import 'dart:convert';

import 'package:contract/contract.dart';
import 'package:test/test.dart';

Map<String, Object?> wire(Map<String, Object?> json) => jsonDecode(jsonEncode(json)) as Map<String, Object?>;

void main() {
  group('omiljeni tereni u ugovoru', () {
    test('spisak oznaka prolazi kroz JSON tekst i nazad', () {
      const dto = FavoritesDto(fieldIds: [1, 3, 7]);

      expect(FavoritesDto.fromJson(wire(dto.toJson())).fieldIds, [1, 3, 7]);
      expect(const FavoritesDto(fieldIds: []).toJson(), {'fieldIds': <int>[]});
    });

    test('odgovor bez spiska ili sa pogrešnim vrednostima nije ispravan', () {
      expect(() => FavoritesDto.fromJson(const {}), throwsFormatException);
      expect(() => FavoritesDto.fromJson(const {'fieldIds': 'x'}), throwsFormatException);
      expect(() => FavoritesDto.fromJson(const {'fieldIds': ['3']}), throwsFormatException);
    });

    test('adrese su iz ugovora', () {
      expect(ApiPaths.favorites, '/favorites');
      expect(ApiPaths.favorite(3), '/favorites/3');
    });
  });
}
