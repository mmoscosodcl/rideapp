import 'package:equatable/equatable.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';

/// Standardized spatial encapsulation matching Blueprint Section 2.E & Section 3.
class SpatialMetadata extends Equatable {
  const SpatialMetadata({
    this.lat,
    this.lng,
    this.accuracy,
    this.altitude,
    required this.timestampUtc,
    this.geohash,
    this.addressText,
    this.streetAddress,
    this.city,
    this.stateRegion,
    this.country,
    this.privacy = GpsPrivacy.cityOnly,
    this.needsReverseGeocode = false,
  });

  final double? lat;
  final double? lng;
  final double? accuracy;
  final double? altitude;
  final DateTime timestampUtc;
  final String? geohash;
  final String? addressText;
  final String? streetAddress;
  final String? city;
  final String? stateRegion;
  final String? country;
  final GpsPrivacy privacy;

  /// True when offline or geocoder unavailable so caller can enqueue `REVERSE_GEOCODE`.
  final bool needsReverseGeocode;

  bool get hasCoordinates => lat != null && lng != null;

  /// Human-readable `lat, lng` formatted according to privacy precision.
  String? get formattedCoordinates {
    if (lat == null || lng == null) return null;
    final decimals = privacy == GpsPrivacy.cityOnly ? 2 : 5;
    return '${lat!.toStringAsFixed(decimals)}, ${lng!.toStringAsFixed(decimals)}';
  }

  /// Canonical UTC timestamp string for watermarks (`YYYY-MM-DD HH:mm UTC`).
  String get formattedUtcTimestamp {
    final u = timestampUtc.toUtc();
    final y = u.year.toString().padLeft(4, '0');
    final m = u.month.toString().padLeft(2, '0');
    final d = u.day.toString().padLeft(2, '0');
    final h = u.hour.toString().padLeft(2, '0');
    final min = u.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $h:$min UTC';
  }

  /// Serializes to Blueprint Section 3 compact Firestore `location` map
  /// (strictly the 7 canonical fields, omitting null values).
  Map<String, dynamic> toFirestoreMap() {
    return <String, dynamic>{
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (accuracy != null) 'accuracy': accuracy,
      if (altitude != null) 'altitude': altitude,
      if (geohash != null && geohash!.isNotEmpty) 'geohash': geohash,
      if (addressText != null && addressText!.isNotEmpty)
        'addressText': addressText,
      'privacy': privacy.firestoreValue,
    };
  }

  /// Serializes full spatial metadata for local device manifest storage.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'lat': lat,
      'lng': lng,
      'accuracy': accuracy,
      'altitude': altitude,
      'timestampUtc': timestampUtc.toUtc().toIso8601String(),
      'geohash': geohash,
      'addressText': addressText,
      'streetAddress': streetAddress,
      'city': city,
      'stateRegion': stateRegion,
      'country': country,
      'privacy': privacy.firestoreValue,
      'needsReverseGeocode': needsReverseGeocode,
    };
  }

  factory SpatialMetadata.fromMap(Map<String, dynamic> map) {
    final rawTs = map['timestampUtc'];
    final ts = rawTs is String
        ? (DateTime.tryParse(rawTs)?.toUtc() ?? DateTime.now().toUtc())
        : DateTime.now().toUtc();
    return SpatialMetadata(
      lat: (map['lat'] as num?)?.toDouble(),
      lng: (map['lng'] as num?)?.toDouble(),
      accuracy: (map['accuracy'] as num?)?.toDouble(),
      altitude: (map['altitude'] as num?)?.toDouble(),
      timestampUtc: ts,
      geohash: map['geohash'] as String?,
      addressText: map['addressText'] as String?,
      streetAddress: map['streetAddress'] as String?,
      city: map['city'] as String?,
      stateRegion: map['stateRegion'] as String?,
      country: map['country'] as String?,
      privacy: GpsPrivacy.fromString(map['privacy'] as String?),
      needsReverseGeocode: (map['needsReverseGeocode'] as bool?) ?? false,
    );
  }

  SpatialMetadata copyWith({
    double? lat,
    bool clearLat = false,
    double? lng,
    bool clearLng = false,
    double? accuracy,
    bool clearAccuracy = false,
    double? altitude,
    bool clearAltitude = false,
    DateTime? timestampUtc,
    String? geohash,
    bool clearGeohash = false,
    String? addressText,
    bool clearAddressText = false,
    String? streetAddress,
    bool clearStreetAddress = false,
    String? city,
    bool clearCity = false,
    String? stateRegion,
    bool clearStateRegion = false,
    String? country,
    bool clearCountry = false,
    GpsPrivacy? privacy,
    bool? needsReverseGeocode,
  }) {
    return SpatialMetadata(
      lat: clearLat ? null : (lat ?? this.lat),
      lng: clearLng ? null : (lng ?? this.lng),
      accuracy: clearAccuracy ? null : (accuracy ?? this.accuracy),
      altitude: clearAltitude ? null : (altitude ?? this.altitude),
      timestampUtc: timestampUtc ?? this.timestampUtc,
      geohash: clearGeohash ? null : (geohash ?? this.geohash),
      addressText: clearAddressText ? null : (addressText ?? this.addressText),
      streetAddress:
          clearStreetAddress ? null : (streetAddress ?? this.streetAddress),
      city: clearCity ? null : (city ?? this.city),
      stateRegion: clearStateRegion ? null : (stateRegion ?? this.stateRegion),
      country: clearCountry ? null : (country ?? this.country),
      privacy: privacy ?? this.privacy,
      needsReverseGeocode: needsReverseGeocode ?? this.needsReverseGeocode,
    );
  }

  @override
  List<Object?> get props => [
        lat,
        lng,
        accuracy,
        altitude,
        timestampUtc,
        geohash,
        addressText,
        streetAddress,
        city,
        stateRegion,
        country,
        privacy,
        needsReverseGeocode,
      ];
}
