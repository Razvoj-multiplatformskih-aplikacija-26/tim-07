import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';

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
  LocationNotice.denied =>
    'Lokacija nije dozvoljena, tereni nisu poređani po udaljenosti.',
  LocationNotice.unavailable => 'Lokacija nije dostupna na ovom uređaju.',
};

String distanceLabel(double km) => km < 1
    ? '${(km * 1000).round()} m'
    : '${km.toStringAsFixed(1)} km';

/// Šta piše uz termin.
String slotStateLabel(SlotState state) {
  return switch (state) {
    SlotState.free => 'Slobodan termin',
    SlotState.taken => 'Zauzet termin',
    SlotState.blocked => 'Teren je blokiran',
    SlotState.past => 'Termin je prošao',
  };
}
