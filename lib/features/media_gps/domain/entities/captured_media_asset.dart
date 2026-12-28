import 'package:equatable/equatable.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';

/// Persisted pair of Dual Media Pipeline assets (Blueprint Section 2.E):
/// 1. High-resolution clean original (`cleanPath`)
/// 2. Watermarked derivative with bottom-right GPS/UTC/`rideapp` overlay (`watermarkedPath`)
class CapturedMediaAsset extends Equatable {
  const CapturedMediaAsset({
    required this.id,
    required this.cleanPath,
    required this.watermarkedPath,
    required this.metadata,
    required this.capturedAtUtc,
    this.sourceLabel = 'camera',
    this.isLocalOnly = true,
  });

  final String id;
  final String cleanPath;
  final String watermarkedPath;
  final SpatialMetadata metadata;
  final DateTime capturedAtUtc;
  final String sourceLabel;
  final bool isLocalOnly;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'cleanPath': cleanPath,
      'watermarkedPath': watermarkedPath,
      'metadata': metadata.toMap(),
      'capturedAtUtc': capturedAtUtc.toUtc().toIso8601String(),
      'sourceLabel': sourceLabel,
      'isLocalOnly': isLocalOnly,
    };
  }

  factory CapturedMediaAsset.fromMap(Map<String, dynamic> map) {
    final rawMeta = map['metadata'];
    final metaMap = rawMeta is Map
        ? Map<String, dynamic>.from(rawMeta)
        : const <String, dynamic>{};
    final rawTs = map['capturedAtUtc'];
    return CapturedMediaAsset(
      id: (map['id'] as String?) ?? '',
      cleanPath: (map['cleanPath'] as String?) ?? '',
      watermarkedPath: (map['watermarkedPath'] as String?) ?? '',
      metadata: SpatialMetadata.fromMap(metaMap),
      capturedAtUtc: rawTs is String
          ? (DateTime.tryParse(rawTs)?.toUtc() ?? DateTime.now().toUtc())
          : DateTime.now().toUtc(),
      sourceLabel: (map['sourceLabel'] as String?) ?? 'camera',
      isLocalOnly: (map['isLocalOnly'] as bool?) ?? true,
    );
  }

  @override
  List<Object?> get props => [
        id,
        cleanPath,
        watermarkedPath,
        metadata,
        capturedAtUtc,
        sourceLabel,
        isLocalOnly,
      ];
}
