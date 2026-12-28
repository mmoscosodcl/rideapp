import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/media_gps/domain/services/geohash_encoder.dart';

/// Pure 3-tier GPS privacy redactor implementing Blueprint Section 2.E:
/// - `exact`: Preserves full coordinates, altitude, accuracy, precision-7 geohash, and full street address.
/// - `cityOnly`: Rounds lat/lng to 2 decimal places (~1.1 km), drops altitude/accuracy, recomputes coarse
///   precision-4 geohash, and strips street-level details to City, State, Country.
/// - `stripped`: Removes all coordinates, altitude, accuracy, geohash, and address fields completely.
class GpsPrivacyRedactor {
  const GpsPrivacyRedactor._();

  static double _roundTwoDecimals(double value) =>
      (value * 100.0).round() / 100.0;

  static SpatialMetadata redact(
    SpatialMetadata raw,
    GpsPrivacy targetPrivacy,
  ) {
    switch (targetPrivacy) {
      case GpsPrivacy.exact:
        final geohash = (raw.lat != null && raw.lng != null)
            ? (raw.geohash ?? GeohashEncoder.encode(raw.lat!, raw.lng!, precision: 7))
            : null;
        final fullAddress = _buildFullAddress(raw);
        return raw.copyWith(
          geohash: geohash,
          addressText: fullAddress,
          clearAddressText: fullAddress == null,
          privacy: GpsPrivacy.exact,
        );

      case GpsPrivacy.cityOnly:
        final roundedLat =
            raw.lat != null ? _roundTwoDecimals(raw.lat!) : null;
        final roundedLng =
            raw.lng != null ? _roundTwoDecimals(raw.lng!) : null;
        final coarseGeohash = (roundedLat != null && roundedLng != null)
            ? GeohashEncoder.encode(roundedLat, roundedLng, precision: 4)
            : null;
        final cityLevelAddress = _buildCityOnlyAddress(raw);

        return SpatialMetadata(
          lat: roundedLat,
          lng: roundedLng,
          accuracy: null,
          altitude: null,
          timestampUtc: raw.timestampUtc,
          geohash: coarseGeohash,
          addressText: cityLevelAddress,
          streetAddress: null,
          city: raw.city,
          stateRegion: raw.stateRegion,
          country: raw.country,
          privacy: GpsPrivacy.cityOnly,
          needsReverseGeocode: raw.needsReverseGeocode,
        );

      case GpsPrivacy.stripped:
        return SpatialMetadata(
          lat: null,
          lng: null,
          accuracy: null,
          altitude: null,
          timestampUtc: raw.timestampUtc,
          geohash: null,
          addressText: null,
          streetAddress: null,
          city: null,
          stateRegion: null,
          country: null,
          privacy: GpsPrivacy.stripped,
          needsReverseGeocode: false,
        );
    }
  }

  static String? _buildFullAddress(SpatialMetadata raw) {
    final parts = <String>[
      if (raw.streetAddress != null && raw.streetAddress!.trim().isNotEmpty)
        raw.streetAddress!.trim(),
      if (raw.city != null && raw.city!.trim().isNotEmpty) raw.city!.trim(),
      if (raw.stateRegion != null && raw.stateRegion!.trim().isNotEmpty)
        raw.stateRegion!.trim(),
      if (raw.country != null && raw.country!.trim().isNotEmpty)
        raw.country!.trim(),
    ];
    if (parts.isNotEmpty) return parts.join(', ');
    final existing = raw.addressText?.trim();
    return (existing != null && existing.isNotEmpty) ? existing : null;
  }

  static String? _buildCityOnlyAddress(SpatialMetadata raw) {
    final parts = <String>[
      if (raw.city != null && raw.city!.trim().isNotEmpty) raw.city!.trim(),
      if (raw.stateRegion != null && raw.stateRegion!.trim().isNotEmpty)
        raw.stateRegion!.trim(),
      if (raw.country != null && raw.country!.trim().isNotEmpty)
        raw.country!.trim(),
    ];
    if (parts.isNotEmpty) return parts.join(', ');

    // Fallback: if only free-text addressText exists, drop the leading street segment.
    final existing = raw.addressText?.trim();
    if (existing == null || existing.isEmpty) return null;
    final segments = existing
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (segments.length >= 2) {
      return segments.sublist(1).join(', ');
    }
    return existing;
  }
}
