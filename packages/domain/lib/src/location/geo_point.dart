import 'dart:math' as math;

final class GeoPoint {
  final double latitude;
  final double longitude;

  const GeoPoint(this.latitude, this.longitude);

  bool get isValid =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;

  @override
  bool operator ==(Object other) =>
      other is GeoPoint &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() => 'GeoPoint($latitude, $longitude)';
}

const earthRadiusKm = 6371.0088;

double distanceKm(GeoPoint from, GeoPoint to) {
  double radians(double degrees) => degrees * math.pi / 180;
  final dLat = radians(to.latitude - from.latitude);
  final dLon = radians(to.longitude - from.longitude);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(radians(from.latitude)) *
          math.cos(radians(to.latitude)) *
          math.pow(math.sin(dLon / 2), 2);
  return 2 * earthRadiusKm * math.asin(math.min(1, math.sqrt(a)));
}
