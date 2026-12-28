import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/media_gps/domain/entities/captured_media_asset.dart';
import 'package:rideapp/features/media_gps/presentation/bloc/media_gps_bloc.dart';
import 'package:rideapp/features/media_gps/presentation/widgets/media_capture_preview_sheet.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';
import 'package:rideapp/features/scores/domain/services/weighted_score_calculator.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_bloc.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_event.dart';

class CreateScoreScreen extends StatefulWidget {
  const CreateScoreScreen({
    super.key,
    required this.workspaceId,
  });

  final String workspaceId;

  @override
  State<CreateScoreScreen> createState() => _CreateScoreScreenState();
}

class _CreateScoreScreenState extends State<CreateScoreScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _reviewController = TextEditingController();

  late final List<ScoreRubricCriterion> _criteria;
  final Map<String, double> _ratings = <String, double>{};
  final Map<String, double> _weights = <String, double>{};
  ScoreVisibility _visibility = ScoreVisibility.public;
  CapturedMediaAsset? _attachedMedia;

  static const List<double> _weightOptions = <double>[0.5, 1.0, 1.5, 2.0, 3.0];

  @override
  void initState() {
    super.initState();
    _criteria = ScoreRubricCriterion.defaultCriteria;
    for (final c in _criteria) {
      _ratings[c.id] = 8.5;
      _weights[c.id] = c.weight;
    }
    // Pre-attach the most recently saved local GPS capture if one already exists.
    final savedMedia = context.read<MediaGpsBloc>().state.savedAssets;
    if (savedMedia.isNotEmpty) {
      _attachedMedia = savedMedia.first;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  double get _computedOverall {
    return WeightedScoreCalculator.calculateOverall(
      ratings: _ratings,
      weights: _weights,
    );
  }

  Future<void> _openMediaCapture() async {
    final result = await Navigator.of(context).push<CapturedMediaAsset>(
      MaterialPageRoute<CapturedMediaAsset>(
        builder: (_) => const MediaCapturePreviewSheet(returnOnSave: true),
      ),
    );
    if (result != null && mounted) {
      setState(() => _attachedMedia = result);
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final authState = context.read<AuthBloc>().state;
    final actorUid = authState.session?.uid;
    if (actorUid == null) return;

    final authorName = authState.profile?.displayName ??
        authState.session?.displayName ??
        'Rider';

    context.read<ScoresBloc>().add(
          ScoreCreateRequested(
            title: _titleController.text.trim(),
            overallScore: _computedOverall,
            ratings: Map<String, double>.from(_ratings),
            weights: Map<String, double>.from(_weights),
            review: _reviewController.text.trim(),
            visibility: _visibility,
            photoCleanUrl: _attachedMedia?.cleanPath,
            photoWatermarkedUrl: _attachedMedia?.watermarkedPath,
            location: _attachedMedia?.metadata,
            authorDisplayName: authorName,
            actorUid: actorUid,
          ),
        );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final overall = _computedOverall;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.scoresCreateTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(
              onPressed: _submit,
              child: Text(l10n.commonSave),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            // Live Overall Weighted Score Banner
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.amber.shade600,
                      child: Text(
                        overall.toStringAsFixed(1),
                        style: const TextStyle(
                          color: Color(0xFF101828),
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.scoresOverallLabel,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                          Text(
                            '${overall.toStringAsFixed(1)} / 10.0',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.scoresTitleLabel,
                prefixIcon: const Icon(Icons.flag_outlined),
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return l10n.scoresTitleError;
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            // Photo + GPS Privacy integration from Sprint 5
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: _attachedMedia != null &&
                        File(_attachedMedia!.watermarkedPath).existsSync()
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(_attachedMedia!.watermarkedPath),
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                        ),
                      )
                    : CircleAvatar(
                        backgroundColor: theme.colorScheme.secondaryContainer,
                        child: const Icon(Icons.add_a_photo_outlined),
                      ),
                title: Text(
                  _attachedMedia != null
                      ? l10n.scoresPhotoAttachedLabel
                      : l10n.scoresAttachPhotoAction,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  _attachedMedia?.metadata.addressText ??
                      _attachedMedia?.metadata.formattedCoordinates ??
                      'Sprint 5 Camera, GPS & Privacy Studio',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: TextButton(
                  onPressed: _openMediaCapture,
                  child: Text(
                    _attachedMedia != null ? l10n.commonEdit : l10n.commonAdd,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.scoresVisibilityLabel,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<ScoreVisibility>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment<ScoreVisibility>(
                  value: ScoreVisibility.private,
                  icon: const Icon(Icons.lock_outline, size: 16),
                  label: Text(l10n.scoresVisibilityPrivate),
                ),
                ButtonSegment<ScoreVisibility>(
                  value: ScoreVisibility.group,
                  icon: const Icon(Icons.group_outlined, size: 16),
                  label: Text(l10n.scoresVisibilityGroup),
                ),
                ButtonSegment<ScoreVisibility>(
                  value: ScoreVisibility.public,
                  icon: const Icon(Icons.public, size: 16),
                  label: Text(l10n.scoresVisibilityPublic),
                ),
              ],
              selected: <ScoreVisibility>{_visibility},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) {
                  setState(() => _visibility = set.first);
                }
              },
            ),
            const SizedBox(height: 18),
            Text(
              l10n.scoresRubricTitle,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ..._criteria.map((criterion) {
              final rating = _ratings[criterion.id] ?? 8.0;
              final weight = _weights[criterion.id] ?? criterion.weight;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              criterion.label,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          DropdownButton<double>(
                            value: _weightOptions.contains(weight) ? weight : 1.0,
                            underline: const SizedBox.shrink(),
                            isDense: true,
                            items: _weightOptions
                                .map(
                                  (w) => DropdownMenuItem<double>(
                                    value: w,
                                    child: Text(
                                      '${l10n.scoresWeightLabel} ${w.toStringAsFixed(1)}x',
                                      style: theme.textTheme.labelSmall,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _weights[criterion.id] = val);
                              }
                            },
                          ),
                          const SizedBox(width: 8),
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              rating.toStringAsFixed(1),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: rating,
                        min: 1.0,
                        max: 10.0,
                        divisions: 18,
                        label: rating.toStringAsFixed(1),
                        onChanged: (val) {
                          setState(() {
                            _ratings[criterion.id] =
                                (val * 10).round() / 10.0;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
            TextFormField(
              controller: _reviewController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.scoresReviewLabel,
                alignLabelWithHint: true,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.star_rounded),
              label: Text(l10n.commonSave),
            ),
          ],
        ),
      ),
    );
  }
}
