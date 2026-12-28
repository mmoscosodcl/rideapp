import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';

enum MediaCaptureSource { camera, gallery, sample }

sealed class MediaGpsEvent extends Equatable {
  const MediaGpsEvent();

  @override
  List<Object?> get props => [];
}

final class MediaGpsLibraryLoaded extends MediaGpsEvent {
  const MediaGpsLibraryLoaded();
}

final class MediaGpsCaptureRequested extends MediaGpsEvent {
  const MediaGpsCaptureRequested({
    required this.source,
    required this.initialPrivacy,
    this.sampleAssetPath = 'assets/images/relevants.jpg',
  });

  final MediaCaptureSource source;
  final GpsPrivacy initialPrivacy;
  final String sampleAssetPath;

  @override
  List<Object?> get props => [source, initialPrivacy, sampleAssetPath];
}

final class MediaGpsPrivacyChanged extends MediaGpsEvent {
  const MediaGpsPrivacyChanged(this.privacy);

  final GpsPrivacy privacy;

  @override
  List<Object?> get props => [privacy];
}

final class MediaGpsDualAssetSaved extends MediaGpsEvent {
  const MediaGpsDualAssetSaved({required this.watermarkedBytes});

  final Uint8List watermarkedBytes;

  @override
  List<Object?> get props => [watermarkedBytes.length];
}

final class MediaGpsAssetDeleted extends MediaGpsEvent {
  const MediaGpsAssetDeleted(this.assetId);

  final String assetId;

  @override
  List<Object?> get props => [assetId];
}

final class MediaGpsDraftCleared extends MediaGpsEvent {
  const MediaGpsDraftCleared();
}

final class MediaGpsFeedbackCleared extends MediaGpsEvent {
  const MediaGpsFeedbackCleared();
}
