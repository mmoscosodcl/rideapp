import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/media_gps/domain/entities/captured_media_asset.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';

enum MediaGpsStatus { idle, processing, ready, saving, failure }

class MediaGpsState extends Equatable {
  const MediaGpsState({
    this.status = MediaGpsStatus.idle,
    this.draftCleanBytes,
    this.draftSourceLabel,
    this.rawMetadata,
    this.redactedMetadata,
    this.activePrivacy = GpsPrivacy.cityOnly,
    this.savedAssets = const <CapturedMediaAsset>[],
    this.latestSavedAsset,
    this.needsQueuedReverseGeocode = false,
    this.errorMessage,
    this.successMessage,
  });

  final MediaGpsStatus status;
  final Uint8List? draftCleanBytes;
  final String? draftSourceLabel;
  final SpatialMetadata? rawMetadata;
  final SpatialMetadata? redactedMetadata;
  final GpsPrivacy activePrivacy;
  final List<CapturedMediaAsset> savedAssets;
  final CapturedMediaAsset? latestSavedAsset;
  final bool needsQueuedReverseGeocode;
  final String? errorMessage;
  final String? successMessage;

  bool get hasDraft => draftCleanBytes != null && redactedMetadata != null;

  MediaGpsState copyWith({
    MediaGpsStatus? status,
    Uint8List? draftCleanBytes,
    bool clearDraft = false,
    String? draftSourceLabel,
    SpatialMetadata? rawMetadata,
    SpatialMetadata? redactedMetadata,
    GpsPrivacy? activePrivacy,
    List<CapturedMediaAsset>? savedAssets,
    CapturedMediaAsset? latestSavedAsset,
    bool clearLatestSaved = false,
    bool? needsQueuedReverseGeocode,
    String? errorMessage,
    bool clearError = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return MediaGpsState(
      status: status ?? this.status,
      draftCleanBytes:
          clearDraft ? null : (draftCleanBytes ?? this.draftCleanBytes),
      draftSourceLabel:
          clearDraft ? null : (draftSourceLabel ?? this.draftSourceLabel),
      rawMetadata: clearDraft ? null : (rawMetadata ?? this.rawMetadata),
      redactedMetadata:
          clearDraft ? null : (redactedMetadata ?? this.redactedMetadata),
      activePrivacy: activePrivacy ?? this.activePrivacy,
      savedAssets: savedAssets ?? this.savedAssets,
      latestSavedAsset: clearLatestSaved
          ? null
          : (latestSavedAsset ?? this.latestSavedAsset),
      needsQueuedReverseGeocode:
          needsQueuedReverseGeocode ?? this.needsQueuedReverseGeocode,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        draftCleanBytes?.length,
        draftSourceLabel,
        rawMetadata,
        redactedMetadata,
        activePrivacy,
        savedAssets,
        latestSavedAsset,
        needsQueuedReverseGeocode,
        errorMessage,
        successMessage,
      ];
}
