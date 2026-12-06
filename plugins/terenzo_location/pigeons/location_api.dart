// Jedino mesto gde je definisana veza Darta i nativnog koda (Kotlin, Swift).
// Posle izmene: `dart run pigeon --input pigeons/location_api.dart` u ovom paketu.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/location_api.g.dart',
    dartPackageName: 'terenzo_location',
    kotlinOut: 'android/src/main/kotlin/rs/terenzo/terenzo_location/LocationApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'rs.terenzo.terenzo_location'),
    swiftOut: 'ios/terenzo_location/Sources/terenzo_location/LocationApi.g.swift',
  ),
)
/// Ishod čitanja lokacije. `found` nosi koordinate, a `denied` i `unavailable` ne.
enum NativeLocationStatus {
  /// Lokacija je pročitana.
  found,

  /// Korisnik nije dao dozvolu (ili ju je ranije odbio).
  denied,

  /// Dozvola postoji, ali lokacije nema: servisi za lokaciju su isključeni, vreme je isteklo ili
  /// platforma nema implementaciju.
  unavailable,
}

class NativeLocation {
  NativeLocation({required this.status, this.latitude, this.longitude});

  NativeLocationStatus status;
  double? latitude;
  double? longitude;
}

@HostApi()
abstract class LocationHostApi {
  /// Čita trenutnu lokaciju; ako dozvola još nije tražena, nativni kod je traži od korisnika.
  @async
  NativeLocation currentLocation();
}
