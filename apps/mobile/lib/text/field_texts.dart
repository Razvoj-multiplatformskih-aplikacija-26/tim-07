import 'package:blocs/blocs.dart';
import 'package:messages/messages.dart';

/// Nazivi redosleda u listi terena.
String sortLabel(FieldSort sort) {
  return switch (sort) {
    FieldSort.none => 'Podrazumevano',
    FieldSort.priceAscending => 'Cena: od najniže',
    FieldSort.priceDescending => 'Cena: od najviše',
    FieldSort.distance => 'Najbliži meni',
  };
}

String locationNoticeLabel(LocationNotice notice) => switch (notice) {
  LocationNotice.denied => locationDeniedMessage,
  LocationNotice.unavailable => locationUnavailableMessage,
};

String distanceLabel(double km) => km < 1
    ? '${(km * 1000).round()} m'
    : '${km.toStringAsFixed(1)} km';
