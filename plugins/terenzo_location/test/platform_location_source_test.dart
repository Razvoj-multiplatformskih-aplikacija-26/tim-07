import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terenzo_location/terenzo_location.dart';
import 'package:terenzo_location/src/location_api.g.dart';

final class _Api implements LocationHostApi {
  _Api(this._answer);

  final Future<NativeLocation> Function() _answer;

  @override
  Future<NativeLocation> currentLocation() => _answer();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

PlatformLocationSource sourceAnswering(Future<NativeLocation> Function() answer) =>
    PlatformLocationSource(api: _Api(answer));

void main() {
  group('PlatformLocationSource', () {
    test('pročitana lokacija postaje LocationFound', () async {
      final source = sourceAnswering(
        () async => NativeLocation(status: NativeLocationStatus.found, latitude: 44.8, longitude: 20.4),
      );

      expect(await source.current(), const LocationFound(GeoPoint(44.8, 20.4)));
    });

    test('odbijena dozvola je LocationDenied', () async {
      final source = sourceAnswering(() async => NativeLocation(status: NativeLocationStatus.denied));

      expect(await source.current(), isA<LocationDenied>());
    });

    test('nedostupna lokacija je LocationUnavailable', () async {
      final source = sourceAnswering(() async => NativeLocation(status: NativeLocationStatus.unavailable));

      expect(await source.current(), isA<LocationUnavailable>());
    });

    test('lokacija bez koordinata ili van opsega nije lokacija', () async {
      final missing = sourceAnswering(() async => NativeLocation(status: NativeLocationStatus.found, latitude: 44.8));
      final outOfRange = sourceAnswering(
        () async => NativeLocation(status: NativeLocationStatus.found, latitude: 91, longitude: 20),
      );

      expect(await missing.current(), isA<LocationUnavailable>());
      expect(await outOfRange.current(), isA<LocationUnavailable>());
    });

    test('platforma bez implementacije ili greška nativnog koda ne ruše aplikaciju', () async {
      final missing = sourceAnswering(() async => throw MissingPluginException());
      final broken = sourceAnswering(() async => throw PlatformException(code: 'channel-error'));

      expect(await missing.current(), isA<LocationUnavailable>());
      expect(await broken.current(), isA<LocationUnavailable>());
    });

    test('bez ijednog handlera na kanalu odgovor je LocationUnavailable', () async {
      TestWidgetsFlutterBinding.ensureInitialized();

      expect(await PlatformLocationSource().current(), isA<LocationUnavailable>());
    });
  });

  group('createLocationSource', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('Android i iOS koriste nativni izvor', () {
      for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
        debugDefaultTargetPlatformOverride = platform;
        expect(createLocationSource(), isA<PlatformLocationSource>());
      }
    });

    test('desktop nema implementaciju: lokacija nije dostupna', () async {
      for (final platform in [TargetPlatform.windows, TargetPlatform.macOS, TargetPlatform.linux]) {
        debugDefaultTargetPlatformOverride = platform;
        final source = createLocationSource();
        expect(source, isA<NoLocationSource>());
        expect(await source.current(), isA<LocationUnavailable>());
      }
    });
  });
}
