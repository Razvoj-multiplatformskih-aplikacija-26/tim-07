import '../models/sports_field.dart';
import 'geo_point.dart';

typedef FieldDistance = ({SportsField field, double? km});

List<FieldDistance> byDistance(Iterable<SportsField> fields, GeoPoint from) {
  final indexed = [
    for (final (index, field) in fields.indexed)
      (
        index: index,
        field: field,
        km: field.location == null ? null : distanceKm(from, field.location!),
      ),
  ];
  indexed.sort((a, b) {
    final x = a.km;
    final y = b.km;
    if (x == null && y == null) return a.index.compareTo(b.index);
    if (x == null) return 1;
    if (y == null) return -1;
    final order = x.compareTo(y);
    return order != 0 ? order : a.index.compareTo(b.index);
  });
  return [for (final entry in indexed) (field: entry.field, km: entry.km)];
}
