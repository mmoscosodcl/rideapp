/// Pure Base32 Geohash encoder/decoder for spatial indexing without external packages.
class GeohashEncoder {
  const GeohashEncoder._();

  static const String _base32 = '0123456789bcdefghjkmnpqrstuvwxyz';

  /// Encodes WGS84 [latitude] (-90..90) and [longitude] (-180..180) into a
  /// Geohash string of length [precision] (default 7 ≈ 150m; 4 ≈ 20km).
  static String encode(
    double latitude,
    double longitude, {
    int precision = 7,
  }) {
    if (latitude < -90.0 || latitude > 90.0) {
      throw ArgumentError.value(
        latitude,
        'latitude',
        'Must be between -90 and 90',
      );
    }
    if (longitude < -180.0 || longitude > 180.0) {
      throw ArgumentError.value(
        longitude,
        'longitude',
        'Must be between -180 and 180',
      );
    }
    if (precision < 1 || precision > 12) {
      throw ArgumentError.value(
        precision,
        'precision',
        'Must be between 1 and 12',
      );
    }

    var minLat = -90.0;
    var maxLat = 90.0;
    var minLng = -180.0;
    var maxLng = 180.0;

    var isEven = true;
    var bit = 0;
    var ch = 0;
    final buffer = StringBuffer();

    while (buffer.length < precision) {
      if (isEven) {
        final mid = (minLng + maxLng) / 2.0;
        if (longitude >= mid) {
          ch = (ch << 1) | 1;
          minLng = mid;
        } else {
          ch = ch << 1;
          maxLng = mid;
        }
      } else {
        final mid = (minLat + maxLat) / 2.0;
        if (latitude >= mid) {
          ch = (ch << 1) | 1;
          minLat = mid;
        } else {
          ch = ch << 1;
          maxLat = mid;
        }
      }
      isEven = !isEven;
      bit++;

      if (bit == 5) {
        buffer.write(_base32[ch]);
        bit = 0;
        ch = 0;
      }
    }

    return buffer.toString();
  }

  /// Decodes a Geohash string back into its center `(lat, lng)` coordinates.
  static ({double lat, double lng}) decodeCenter(String geohash) {
    final normalized = geohash.trim().toLowerCase();
    if (normalized.isEmpty) {
      throw ArgumentError('Geohash must not be empty.');
    }

    var minLat = -90.0;
    var maxLat = 90.0;
    var minLng = -180.0;
    var maxLng = 180.0;
    var isEven = true;

    for (var i = 0; i < normalized.length; i++) {
      final cd = _base32.indexOf(normalized[i]);
      if (cd < 0) {
        throw ArgumentError('Invalid geohash character: ${normalized[i]}');
      }
      for (var mask = 16; mask > 0; mask >>= 1) {
        if (isEven) {
          final mid = (minLng + maxLng) / 2.0;
          if ((cd & mask) != 0) {
            minLng = mid;
          } else {
            maxLng = mid;
          }
        } else {
          final mid = (minLat + maxLat) / 2.0;
          if ((cd & mask) != 0) {
            minLat = mid;
          } else {
            maxLat = mid;
          }
        }
        isEven = !isEven;
      }
    }

    return (
      lat: (minLat + maxLat) / 2.0,
      lng: (minLng + maxLng) / 2.0,
    );
  }
}
