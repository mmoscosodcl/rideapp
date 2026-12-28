import 'package:flutter_test/flutter_test.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/media_gps/domain/services/gps_privacy_redactor.dart';

void main() {
  final rawSantiago = SpatialMetadata(
    lat: -33.44889,
    lng: -70.66927,
    accuracy: 4.2,
    altitude: 570.0,
    timestampUtc: DateTime.utc(2026, 12, 28, 12, 30),
    geohash: '66j8d5f',
    streetAddress: 'Av. Libertador Bernardo OHiggins 1449',
    city: 'Santiago',
    stateRegion: 'Región Metropolitana',
    country: 'Chile',
    addressText:
        'Av. Libertador Bernardo OHiggins 1449, Santiago, Región Metropolitana, Chile',
    privacy: GpsPrivacy.exact,
  );

  group('GpsPrivacyRedactor', () {
    test('exact preserves full coordinates, altitude, accuracy, geohash, and street', () {
      final result = GpsPrivacyRedactor.redact(rawSantiago, GpsPrivacy.exact);

      expect(result.privacy, GpsPrivacy.exact);
      expect(result.lat, -33.44889);
      expect(result.lng, -70.66927);
      expect(result.accuracy, 4.2);
      expect(result.altitude, 570.0);
      expect(result.geohash, '66j8d5f');
      expect(result.formattedCoordinates, '-33.44889, -70.66927');
      expect(result.addressText, contains('OHiggins 1449'));
    });

    test('cityOnly rounds to 2 decimals (~1.1 km), drops altitude/accuracy, and strips street', () {
      final result = GpsPrivacyRedactor.redact(rawSantiago, GpsPrivacy.cityOnly);

      expect(result.privacy, GpsPrivacy.cityOnly);
      expect(result.lat, -33.45);
      expect(result.lng, -70.67);
      expect(result.formattedCoordinates, '-33.45, -70.67');
      expect(result.accuracy, isNull);
      expect(result.altitude, isNull);
      expect(result.streetAddress, isNull);
      expect(result.geohash, '66j9');
      expect(result.addressText, 'Santiago, Región Metropolitana, Chile');
      expect(result.addressText, isNot(contains('OHiggins')));
    });

    test('cityOnly falls back cleanly when only free-text addressText exists', () {
      final freeText = SpatialMetadata(
        lat: -33.44889,
        lng: -70.66927,
        timestampUtc: DateTime.utc(2026, 12, 28, 12, 30),
        addressText: '123 Trail Road, Valparaíso, Chile',
      );
      final result = GpsPrivacyRedactor.redact(freeText, GpsPrivacy.cityOnly);
      expect(result.addressText, 'Valparaíso, Chile');
    });

    test('stripped removes all spatial coordinates, geohash, altitude, accuracy, and address', () {
      final result = GpsPrivacyRedactor.redact(rawSantiago, GpsPrivacy.stripped);

      expect(result.privacy, GpsPrivacy.stripped);
      expect(result.hasCoordinates, isFalse);
      expect(result.lat, isNull);
      expect(result.lng, isNull);
      expect(result.accuracy, isNull);
      expect(result.altitude, isNull);
      expect(result.geohash, isNull);
      expect(result.addressText, isNull);
      expect(result.streetAddress, isNull);
      expect(result.city, isNull);
      expect(result.country, isNull);
      expect(result.timestampUtc, rawSantiago.timestampUtc);
    });
  });
}
