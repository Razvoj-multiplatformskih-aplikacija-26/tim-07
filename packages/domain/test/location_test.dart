import 'package:domain/domain.dart';
import 'package:test/test.dart';

SportsField at(int id, GeoPoint? location) => SportsField(
  id: FieldId(id),
  ownerId: const UserId(1),
  name: 'Teren $id',
  description: '',
  sport: SportType.football,
  address: 'Adresa $id',
  city: 'Beograd',
  location: location,
  pricePerHour: 1000,
  contactPhone: '0601234567',
  confirmationMode: ConfirmationMode.manual,
);

void main() {
  const belgrade = GeoPoint(44.8125, 20.4612);
  const noviSad = GeoPoint(45.2671, 19.8335);

  group('udaljenost', () {
    test('Beograd i Novi Sad su oko 70 km vazdušnom linijom', () {
      expect(distanceKm(belgrade, noviSad), closeTo(70, 2));
    });

    test('ista tačka je na nuli, a udaljenost ne zavisi od smera', () {
      expect(distanceKm(belgrade, belgrade), 0);
      expect(distanceKm(noviSad, belgrade), distanceKm(belgrade, noviSad));
    });

    test('suprotne tačke na Zemlji su na pola obima', () {
      expect(
        distanceKm(const GeoPoint(0, 0), const GeoPoint(0, 180)),
        closeTo(20015, 1),
      );
    });

    test('tačka van opsega nije ispravna', () {
      expect(belgrade.isValid, isTrue);
      expect(const GeoPoint(91, 0).isValid, isFalse);
      expect(const GeoPoint(0, -181).isValid, isFalse);
      expect(const GeoPoint(double.nan, 0).isValid, isFalse);
    });
  });

  group('tereni po udaljenosti', () {
    test('najbliži je prvi, tereni bez koordinata idu na kraj redom kojim su stigli', () {
      final far = at(1, noviSad);
      final unknownA = at(2, null);
      final near = at(3, const GeoPoint(44.81, 20.46));
      final unknownB = at(4, null);

      final sorted = byDistance([far, unknownA, near, unknownB], belgrade);

      expect([for (final e in sorted) e.field.id.value], [3, 1, 2, 4]);
      expect(sorted.first.km, lessThan(1));
      expect(sorted.last.km, isNull);
    });

    test('tereni na istoj udaljenosti ostaju redom kojim su stigli', () {
      final sorted = byDistance([at(7, noviSad), at(5, noviSad)], belgrade);

      expect([for (final e in sorted) e.field.id.value], [7, 5]);
    });
  });

  group('provera podataka terena', () {
    Set<FieldDataError> check(GeoPoint? location) => validateFieldDetails(
      name: 'Teren',
      address: 'Adresa',
      city: 'Grad',
      pricePerHour: 100,
      contactPhone: '0601234567',
      location: location,
    );

    test('koordinate nisu obavezne, ali moraju biti u opsegu', () {
      expect(check(null), isEmpty);
      expect(check(belgrade), isEmpty);
      expect(check(const GeoPoint(100, 20)), {FieldDataError.invalidLocation});
    });
  });

  test('platforma bez lokacije kaže da lokacija nije dostupna', () async {
    expect(await const NoLocationSource().current(), isA<LocationUnavailable>());
  });
}
