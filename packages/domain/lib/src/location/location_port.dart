import 'geo_point.dart';

sealed class LocationReading {
  const LocationReading();
}

final class LocationFound extends LocationReading {
  final GeoPoint point;

  const LocationFound(this.point);

  @override
  bool operator ==(Object other) => other is LocationFound && other.point == point;

  @override
  int get hashCode => point.hashCode;
}

final class LocationDenied extends LocationReading {
  const LocationDenied();
}

final class LocationUnavailable extends LocationReading {
  const LocationUnavailable();
}

abstract interface class LocationSource {
  Future<LocationReading> current();
}

final class NoLocationSource implements LocationSource {
  const NoLocationSource();

  @override
  Future<LocationReading> current() async => const LocationUnavailable();
}
