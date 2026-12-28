import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/core/services/pending_job.dart';
import 'package:rideapp/core/services/sync_queue_bloc.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/media_gps/domain/entities/captured_media_asset.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/media_gps/presentation/bloc/media_gps_bloc.dart';
import 'package:rideapp/features/media_gps/presentation/bloc/media_gps_event.dart';
import 'package:rideapp/features/media_gps/presentation/bloc/media_gps_state.dart';
import 'package:rideapp/features/media_gps/presentation/widgets/watermarked_photo_frame.dart';

/// Reusable Camera, GPS Watermark & 3-Tier Privacy Preview screen/sheet.
///
/// Used standalone at `/media-gps` in Sprint 5 and embedded directly by Sprint 6
/// (`CreateScoreScreen`) and Notes media attachments.
class MediaCapturePreviewSheet extends StatefulWidget {
  const MediaCapturePreviewSheet({
    super.key,
    this.returnOnSave = false,
  });

  /// When true, pops the route returning the newly saved [CapturedMediaAsset].
  final bool returnOnSave;

  @override
  State<MediaCapturePreviewSheet> createState() =>
      _MediaCapturePreviewSheetState();
}

class _MediaCapturePreviewSheetState extends State<MediaCapturePreviewSheet> {
  final GlobalKey _watermarkBoundaryKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    context.read<MediaGpsBloc>().add(const MediaGpsLibraryLoaded());
  }

  GpsPrivacy _defaultPrivacy(BuildContext context) {
    return context.read<AuthBloc>().state.profile?.preferences.gpsPrivacyDefault ??
        GpsPrivacy.exact;
  }

  void _triggerCapture(MediaCaptureSource source) {
    context.read<MediaGpsBloc>().add(
          MediaGpsCaptureRequested(
            source: source,
            initialPrivacy: _defaultPrivacy(context),
          ),
        );
  }

  Future<void> _saveDualAssets(MediaGpsState state) async {
    if (!state.hasDraft) return;
    try {
      final watermarkedPng = await captureWatermarkedPngBytes(
        _watermarkBoundaryKey,
      );
      if (!mounted) return;

      // Enqueue REVERSE_GEOCODE job if address could not be resolved while offline.
      if (state.needsQueuedReverseGeocode && state.rawMetadata != null) {
        final raw = state.rawMetadata!;
        final now = DateTime.now().toUtc();
        context.read<SyncQueueBloc>().add(
              SyncQueueJobEnqueued(
                PendingJob(
                  id: 'geocode_${now.microsecondsSinceEpoch}',
                  actionType: PendingJobAction.reverseGeocode,
                  payload: <String, dynamic>{
                    'lat': raw.lat,
                    'lng': raw.lng,
                    'privacy': state.activePrivacy.firestoreValue,
                  },
                  createdAt: now,
                ),
              ),
            );
      }

      context.read<MediaGpsBloc>().add(
            MediaGpsDualAssetSaved(watermarkedBytes: watermarkedPng),
          );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Watermark render error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return BlocConsumer<MediaGpsBloc, MediaGpsState>(
      listenWhen: (prev, curr) =>
          prev.errorMessage != curr.errorMessage ||
          prev.successMessage != curr.successMessage,
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.errorMessage!)),
          );
          context.read<MediaGpsBloc>().add(const MediaGpsFeedbackCleared());
        } else if (state.successMessage == 'saved_local') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.mediaGpsSavedLocalMessage)),
          );
          context.read<MediaGpsBloc>().add(const MediaGpsFeedbackCleared());
          if (widget.returnOnSave && state.latestSavedAsset != null) {
            Navigator.of(context).pop<CapturedMediaAsset>(
              state.latestSavedAsset,
            );
          }
        }
      },
      builder: (context, state) {
        final isBusy = state.status == MediaGpsStatus.processing ||
            state.status == MediaGpsStatus.saving;

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.mediaGpsTitle),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.sd_storage_outlined, size: 16),
                  label: Text(
                    'Local',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              // Capture source actions
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: isBusy
                        ? null
                        : () => _triggerCapture(MediaCaptureSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: Text(l10n.mediaCaptureCamera),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: isBusy
                        ? null
                        : () => _triggerCapture(MediaCaptureSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(l10n.mediaCaptureGallery),
                  ),
                  OutlinedButton.icon(
                    onPressed: isBusy
                        ? null
                        : () => _triggerCapture(MediaCaptureSource.sample),
                    icon: const Icon(Icons.landscape_outlined),
                    label: Text(l10n.mediaCaptureSample),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (state.status == MediaGpsStatus.processing)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (state.hasDraft) ...[
                WatermarkedPhotoFrame(
                  boundaryKey: _watermarkBoundaryKey,
                  imageBytes: state.draftCleanBytes!,
                  metadata: state.redactedMetadata!,
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.mediaGpsPrivacyLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<GpsPrivacy>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment<GpsPrivacy>(
                      value: GpsPrivacy.exact,
                      icon: const Icon(Icons.my_location, size: 16),
                      label: Text(
                        l10n.privacyExact,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment<GpsPrivacy>(
                      value: GpsPrivacy.cityOnly,
                      icon: const Icon(Icons.location_city, size: 16),
                      label: Text(
                        l10n.privacyCityOnly,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment<GpsPrivacy>(
                      value: GpsPrivacy.stripped,
                      icon: const Icon(Icons.location_off_outlined, size: 16),
                      label: Text(
                        l10n.privacyStripped,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  selected: <GpsPrivacy>{state.activePrivacy},
                  onSelectionChanged: (selected) {
                    if (selected.isNotEmpty) {
                      context.read<MediaGpsBloc>().add(
                            MediaGpsPrivacyChanged(selected.first),
                          );
                    }
                  },
                ),
                const SizedBox(height: 14),
                _SpatialMetadataCard(metadata: state.redactedMetadata!),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: isBusy ? null : () => _saveDualAssets(state),
                  icon: state.status == MediaGpsStatus.saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_alt_rounded),
                  label: Text(l10n.mediaGpsSaveDualAction),
                ),
              ] else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(
                          Icons.add_a_photo_outlined,
                          size: 44,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.mediaGpsEmptyLibrary,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.mediaGpsStorageModeLocal,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (state.savedAssets.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  '${l10n.mediaGpsLocalLibraryTitle} (${state.savedAssets.length})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                ...state.savedAssets.map(
                  (asset) => _SavedCaptureTile(
                    asset: asset,
                    onDelete: () => context.read<MediaGpsBloc>().add(
                          MediaGpsAssetDeleted(asset.id),
                        ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SpatialMetadataCard extends StatelessWidget {
  const _SpatialMetadataCard({required this.metadata});

  final SpatialMetadata metadata;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final redacted = l10n.mediaGpsRedactedValue;

    final altAcc = (metadata.altitude != null || metadata.accuracy != null)
        ? '${metadata.altitude?.toStringAsFixed(0) ?? '—'} m / '
            '±${metadata.accuracy?.toStringAsFixed(1) ?? '—'} m'
        : redacted;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.gps_fixed_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.mediaGpsMetadataTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 16),
            _MetadataRow(
              label: l10n.mediaGpsCoordinatesLabel,
              value: metadata.formattedCoordinates ?? redacted,
              isRedacted: metadata.formattedCoordinates == null,
            ),
            _MetadataRow(
              label: l10n.mediaGpsGeohashLabel,
              value: metadata.geohash ?? redacted,
              isRedacted: metadata.geohash == null,
            ),
            _MetadataRow(
              label: l10n.mediaGpsAddressLabel,
              value: metadata.addressText ?? redacted,
              isRedacted: metadata.addressText == null,
            ),
            _MetadataRow(
              label: l10n.mediaGpsAltitudeAccuracyLabel,
              value: altAcc,
              isRedacted: altAcc == redacted,
            ),
          ],
        ),
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({
    required this.label,
    required this.value,
    required this.isRedacted,
  });

  final String label;
  final String value;
  final bool isRedacted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: isRedacted ? FontWeight.w500 : FontWeight.w700,
                fontStyle: isRedacted ? FontStyle.italic : FontStyle.normal,
                color: isRedacted
                    ? theme.colorScheme.outline
                    : theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedCaptureTile extends StatelessWidget {
  const _SavedCaptureTile({
    required this.asset,
    required this.onDelete,
  });

  final CapturedMediaAsset asset;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final privacyLabel = switch (asset.metadata.privacy) {
      GpsPrivacy.exact => l10n.privacyExact,
      GpsPrivacy.cityOnly => l10n.privacyCityOnly,
      GpsPrivacy.stripped => l10n.privacyStripped,
    };

    final thumbFile = File(asset.watermarkedPath);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 56,
            height: 56,
            child: thumbFile.existsSync()
                ? Image.file(thumbFile, fit: BoxFit.cover)
                : const Icon(Icons.image_outlined),
          ),
        ),
        title: Text(
          asset.metadata.addressText ??
              asset.metadata.formattedCoordinates ??
              l10n.privacyStripped,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '$privacyLabel • Clean + Watermarked (${asset.metadata.formattedUtcTimestamp})',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: onDelete,
        ),
      ),
    );
  }
}
