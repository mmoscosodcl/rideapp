import 'dart:typed_data';

import 'package:rideapp/features/media_gps/domain/entities/captured_media_asset.dart';

class StoredMediaPair {
  const StoredMediaPair({
    required this.cleanPath,
    required this.watermarkedPath,
    this.isLocalOnly = true,
  });

  final String cleanPath;
  final String watermarkedPath;
  final bool isLocalOnly;
}

/// Pluggable storage contract for the Dual Media Pipeline.
///
/// Sprint 5 binds this to [LocalMediaStorageRepository] (Spark-free local disk
/// persistence). Upgrading to Blaze Cloud Storage later requires swapping only
/// this single adapter implementation.
abstract class MediaStorageRepository {
  Future<StoredMediaPair> saveDualMedia({
    required String assetId,
    required Uint8List cleanBytes,
    required Uint8List watermarkedBytes,
  });

  Future<List<CapturedMediaAsset>> listAssets();

  Future<void> saveAssetRecord(CapturedMediaAsset asset);

  Future<void> deleteAsset(String assetId);
}
