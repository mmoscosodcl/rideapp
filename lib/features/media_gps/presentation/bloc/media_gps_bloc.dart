import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/media_gps/domain/entities/captured_media_asset.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/media_gps/domain/repositories/camera_repository.dart';
import 'package:rideapp/features/media_gps/domain/repositories/location_repository.dart';
import 'package:rideapp/features/media_gps/domain/repositories/media_storage_repository.dart';
import 'package:rideapp/features/media_gps/domain/services/gps_privacy_redactor.dart';
import 'package:rideapp/features/media_gps/presentation/bloc/media_gps_event.dart';
import 'package:rideapp/features/media_gps/presentation/bloc/media_gps_state.dart';

class MediaGpsBloc extends Bloc<MediaGpsEvent, MediaGpsState> {
  MediaGpsBloc({
    required CameraRepository cameraRepository,
    required LocationRepository locationRepository,
    required MediaStorageRepository storageRepository,
  })  : _cameraRepository = cameraRepository,
        _locationRepository = locationRepository,
        _storageRepository = storageRepository,
        super(const MediaGpsState()) {
    on<MediaGpsLibraryLoaded>(_onLibraryLoaded);
    on<MediaGpsCaptureRequested>(_onCaptureRequested);
    on<MediaGpsPrivacyChanged>(_onPrivacyChanged);
    on<MediaGpsDualAssetSaved>(_onDualAssetSaved);
    on<MediaGpsAssetDeleted>(_onAssetDeleted);
    on<MediaGpsDraftCleared>(_onDraftCleared);
    on<MediaGpsFeedbackCleared>(_onFeedbackCleared);
  }

  final CameraRepository _cameraRepository;
  final LocationRepository _locationRepository;
  final MediaStorageRepository _storageRepository;

  Future<void> _onLibraryLoaded(
    MediaGpsLibraryLoaded event,
    Emitter<MediaGpsState> emit,
  ) async {
    try {
      final assets = await _storageRepository.listAssets();
      emit(state.copyWith(savedAssets: assets, clearError: true));
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> _onCaptureRequested(
    MediaGpsCaptureRequested event,
    Emitter<MediaGpsState> emit,
  ) async {
    emit(
      state.copyWith(
        status: MediaGpsStatus.processing,
        clearError: true,
        clearSuccess: true,
      ),
    );

    try {
      final PickedMediaResult? picked;
      switch (event.source) {
        case MediaCaptureSource.camera:
          picked = await _cameraRepository.pickFromCamera();
        case MediaCaptureSource.gallery:
          picked = await _cameraRepository.pickFromGallery();
        case MediaCaptureSource.sample:
          picked = await _cameraRepository.loadSampleAsset(
            event.sampleAssetPath,
          );
      }

      if (picked == null) {
        emit(
          state.copyWith(
            status: state.hasDraft ? MediaGpsStatus.ready : MediaGpsStatus.idle,
          ),
        );
        return;
      }

      SpatialMetadata rawMetadata;
      String? locationWarning;
      try {
        rawMetadata = await _locationRepository.getCurrentSpatialMetadata(
          defaultPrivacy: event.initialPrivacy,
        );
      } on Failure catch (f) {
        locationWarning = f.message;
        rawMetadata = SpatialMetadata(
          timestampUtc: DateTime.now().toUtc(),
          privacy: GpsPrivacy.stripped,
        );
      } catch (e) {
        locationWarning = e.toString();
        rawMetadata = SpatialMetadata(
          timestampUtc: DateTime.now().toUtc(),
          privacy: GpsPrivacy.stripped,
        );
      }

      final effectivePrivacy =
          rawMetadata.hasCoordinates ? event.initialPrivacy : GpsPrivacy.stripped;
      final redacted = GpsPrivacyRedactor.redact(rawMetadata, effectivePrivacy);

      emit(
        state.copyWith(
          status: MediaGpsStatus.ready,
          draftCleanBytes: picked.bytes,
          draftSourceLabel: picked.sourceLabel,
          rawMetadata: rawMetadata,
          redactedMetadata: redacted,
          activePrivacy: effectivePrivacy,
          needsQueuedReverseGeocode: rawMetadata.needsReverseGeocode &&
              effectivePrivacy != GpsPrivacy.stripped,
          errorMessage: locationWarning,
          clearError: locationWarning == null,
        ),
      );
    } on Failure catch (f) {
      emit(
        state.copyWith(
          status: MediaGpsStatus.failure,
          errorMessage: f.message,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: MediaGpsStatus.failure,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  void _onPrivacyChanged(
    MediaGpsPrivacyChanged event,
    Emitter<MediaGpsState> emit,
  ) {
    final raw = state.rawMetadata;
    if (raw == null) {
      emit(state.copyWith(activePrivacy: event.privacy));
      return;
    }

    final redacted = GpsPrivacyRedactor.redact(raw, event.privacy);
    emit(
      state.copyWith(
        activePrivacy: event.privacy,
        redactedMetadata: redacted,
        needsQueuedReverseGeocode:
            raw.needsReverseGeocode && event.privacy != GpsPrivacy.stripped,
        clearError: true,
      ),
    );
  }

  Future<void> _onDualAssetSaved(
    MediaGpsDualAssetSaved event,
    Emitter<MediaGpsState> emit,
  ) async {
    final cleanBytes = state.draftCleanBytes;
    final redacted = state.redactedMetadata;
    if (cleanBytes == null || redacted == null) return;

    emit(
      state.copyWith(
        status: MediaGpsStatus.saving,
        clearError: true,
        clearSuccess: true,
      ),
    );

    try {
      final now = DateTime.now().toUtc();
      final assetId = 'media_${now.microsecondsSinceEpoch}';
      final pair = await _storageRepository.saveDualMedia(
        assetId: assetId,
        cleanBytes: cleanBytes,
        watermarkedBytes: event.watermarkedBytes,
      );

      final record = CapturedMediaAsset(
        id: assetId,
        cleanPath: pair.cleanPath,
        watermarkedPath: pair.watermarkedPath,
        metadata: redacted,
        capturedAtUtc: now,
        sourceLabel: state.draftSourceLabel ?? 'camera',
        isLocalOnly: pair.isLocalOnly,
      );

      await _storageRepository.saveAssetRecord(record);
      final updatedList = await _storageRepository.listAssets();

      emit(
        state.copyWith(
          status: MediaGpsStatus.ready,
          savedAssets: updatedList,
          latestSavedAsset: record,
          successMessage: 'saved_local',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: MediaGpsStatus.ready,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> _onAssetDeleted(
    MediaGpsAssetDeleted event,
    Emitter<MediaGpsState> emit,
  ) async {
    try {
      await _storageRepository.deleteAsset(event.assetId);
      final updatedList = await _storageRepository.listAssets();
      emit(state.copyWith(savedAssets: updatedList));
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  void _onDraftCleared(
    MediaGpsDraftCleared event,
    Emitter<MediaGpsState> emit,
  ) {
    emit(
      state.copyWith(
        status: MediaGpsStatus.idle,
        clearDraft: true,
        clearError: true,
        clearSuccess: true,
      ),
    );
  }

  void _onFeedbackCleared(
    MediaGpsFeedbackCleared event,
    Emitter<MediaGpsState> emit,
  ) {
    emit(state.copyWith(clearError: true, clearSuccess: true));
  }
}
