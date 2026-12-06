import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'location_api.g.dart';

/// Adapter porta [LocationSource] nad nativnim kodom (Kotlin, Swift).
///
/// Nikada ne baca grešku: sve što nije lokacija ili odbijena dozvola je
/// [LocationUnavailable], pa ekran uvek može da kaže korisniku šta se desilo.
final class PlatformLocationSource implements LocationSource {
  PlatformLocationSource({LocationHostApi? api}) : _api = api ?? LocationHostApi();

  final LocationHostApi _api;

  @override
  Future<LocationReading> current() async {
    final NativeLocation reading;
    try {
      reading = await _api.currentLocation();
    } on MissingPluginException {
      // Platforma bez nativne implementacije (desktop, veb).
      return const LocationUnavailable();
    } on PlatformException {
      return const LocationUnavailable();
    }
    switch (reading.status) {
      case NativeLocationStatus.found:
        final latitude = reading.latitude;
        final longitude = reading.longitude;
        if (latitude == null || longitude == null) return const LocationUnavailable();
        final point = GeoPoint(latitude, longitude);
        return point.isValid ? LocationFound(point) : const LocationUnavailable();
      case NativeLocationStatus.denied:
        return const LocationDenied();
      case NativeLocationStatus.unavailable:
        return const LocationUnavailable();
    }
  }
}

/// Izvor lokacije za platformu na kojoj aplikacija radi: nativni na Androidu i
/// iOS-u, a drugde [NoLocationSource], koji uvek kaže da lokacija nije dostupna.
LocationSource createLocationSource() {
  if (kIsWeb) return const NoLocationSource();
  return switch (defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => PlatformLocationSource(),
    _ => const NoLocationSource(),
  };
}
