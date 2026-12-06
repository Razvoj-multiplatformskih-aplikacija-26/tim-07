import 'package:contract/contract.dart';
import 'package:domain/domain.dart';
import 'package:mapping/mapping.dart';
import 'package:test/test.dart';

void main() {
  group('omiljeni tereni: domen i ugovor', () {
    test('oznake idu u ugovor poređane, a nazad kao skup', () {
      final dto = {const FieldId(7), const FieldId(2), const FieldId(5)}.toFavoritesDto();

      expect(dto.fieldIds, [2, 5, 7]);
      expect(dto.toDomain(), {const FieldId(2), const FieldId(5), const FieldId(7)});
    });

    test('prazan spisak ostaje prazan', () {
      expect(const <FieldId>{}.toFavoritesDto().fieldIds, isEmpty);
      expect(const FavoritesDto(fieldIds: []).toDomain(), isEmpty);
    });
  });
}
