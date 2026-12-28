import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:geolocator/geolocator.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/media_gps/domain/repositories/location_repository.dart';
import 'package:rideapp/features/media_gps/domain/services/geohash_encoder.dart';

class DeviceLocationRepository implements LocationRepository {
  const DeviceLocationRepository();

  @override
  Future<SpatialMetadata> getCurrentSpatialMetadata({
    GpsPrivacy defaultPrivacy = GpsPrivacy.exact,
  }) async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const ValidationFailure(
        'Location services are disabled on this device.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const ValidationFailure(
        'Location permission denied. Enable location access to stamp GPS metadata.',
      );
    }

    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
    } catch (_) {
      position = await Geolocator.getLastKnownPosition();
    }

    if (position == null) {
      throw const ValidationFailure(
        'Unable to acquire a GPS fix right now. Try moving outdoors or setting emulator GPS.',
      );
    }

    final raw = SpatialMetadata(
      lat: position.latitude,
      lng: position.longitude,
      accuracy: position.accuracy,
      altitude: position.altitude,
      timestampUtc: position.timestamp.toUtc(),
      geohash: GeohashEncoder.encode(
        position.latitude,
        position.longitude,
        precision: 7,
      ),
      privacy: GpsPrivacy.exact,
    );

    return reverseGeocode(raw);
  }

  @override
  Future<SpatialMetadata> reverseGeocode(SpatialMetadata raw) async {
    if (raw.lat == null || raw.lng == null) {
      return raw;
    }

    try {
      final placemarks = await geocoding.placemarkFromCoordinates(
        raw.lat!,
        raw.lng!,
      );
      if (placemarks.isEmpty) {
        return raw.copyWith(needsReverseGeocode: true);
      }

      final place = placemarks.first;
      final street = _nonEmpty(place.street) ??
          _nonEmpty(
            [place.thoroughfare, place.subThoroughfare]
                .whereType<String>()
                .where((s) => s.trim().isNotEmpty)
                .join(' '),
          );
      final city = _nonEmpty(place.locality) ??
          _nonEmpty(place.subAdministrativeArea);
      final stateRegion = _nonEmpty(place.administrativeArea);
      final country = _nonEmpty(place.country);

      final parts = <String>[
        if (street != null) street,
        if (city != null) city,
        if (stateRegion != null) stateRegion,
        if (country != null) country,
      ];

      return raw.copyWith(
        streetAddress: street,
        city: city,
        stateRegion: stateRegion,
        country: country,
        addressText: parts.isNotEmpty ? parts.join(', ') : null,
        needsReverseGeocode: parts.isEmpty,
      );
    } catch (_) {
      // Offline or geocoder unavailable: keep coordinates and mark for queued lookup.
      return raw.copyWith(needsReverseGeocode: true);
    }
  }

  String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }
}
