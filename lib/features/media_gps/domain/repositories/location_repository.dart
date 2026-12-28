import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';

/// Domain contract for acquiring live device GPS coordinates & reverse geocoding.
abstract class LocationRepository {
  Future<SpatialMetadata> getCurrentSpatialMetadata({
    GpsPrivacy defaultPrivacy = GpsPrivacy.exact,
  });

  Future<SpatialMetadata> reverseGeocode(SpatialMetadata raw);
}
