import 'package:flutter_test/flutter_test.dart';
import 'package:rideapp/features/media_gps/domain/services/geohash_encoder.dart';

void main() {
  group('GeohashEncoder', () {
    test('encodes known global coordinates with standard Base32 geohash', () {
      // Santiago, Chile (-33.4489, -70.6693) -> "66j9..."
      final santiago7 = GeohashEncoder.encode(-33.4489, -70.6693, precision: 7);
      expect(santiago7.length, 7);
      expect(santiago7.startsWith('66j9'), isTrue);

      // Coarse city-level precision-4 geohash
      final santiago4 = GeohashEncoder.encode(-33.45, -70.67, precision: 4);
      expect(santiago4, '66j9');

      // Known canonical reference: (42.6, -5.6) -> "ezs42"
      expect(GeohashEncoder.encode(42.6, -5.6, precision: 5), 'ezs42');
    });

    test('round-trips encoded geohash center within expected cell tolerance', () {
      const lat = -33.4489;
      const lng = -70.6693;
      final hash = GeohashEncoder.encode(lat, lng, precision: 7);
      final decoded = GeohashEncoder.decodeCenter(hash);

      expect((decoded.lat - lat).abs(), lessThan(0.002));
      expect((decoded.lng - lng).abs(), lessThan(0.002));
    });

    test('validates coordinate and precision ranges', () {
      expect(
        () => GeohashEncoder.encode(91.0, 0.0),
        throwsArgumentError,
      );
      expect(
        () => GeohashEncoder.encode(0.0, -181.0),
        throwsArgumentError,
      );
      expect(
        () => GeohashEncoder.encode(0.0, 0.0, precision: 0),
        throwsArgumentError,
      );
      expect(
        () => GeohashEncoder.decodeCenter(''),
        throwsArgumentError,
      );
    });
  });
}
