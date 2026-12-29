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
import 'package:rideapp/features/scores/presentation/bloc/scores_state.dart';
import 'package:rideapp/features/scores/presentation/widgets/score_category_ui_helper.dart';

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

  late List<ScoreRubricCriterion> _criteria;
  final Map<String, double> _ratings = <String, double>{};
  final Map<String, double> _weights = <String, double>{};

  ScoreCategoryEntity _selectedCategory =
      ScoreCategoryEntity.builtInCategories.first;
  ScoringMode _scoringMode = ScoringMode.rubric;
  int _likertValue = 5;
  bool _isLiked = true;
  ScoreVisibility _visibility = ScoreVisibility.public;
  CapturedMediaAsset? _attachedMedia;
  bool _mediaManuallySelected = false;

  static const List<double> _weightOptions = <double>[0.5, 1.0, 1.5, 2.0, 3.0];

  @override
  void initState() {
    super.initState();
    _criteria = List<ScoreRubricCriterion>.from(
      ScoreRubricCriterion.defaultCriteria,
    );
    for (final c in _criteria) {
      _ratings[c.id] = 8.5;
      _weights[c.id] = c.weight;
    }
    // Pre-attach the most recently saved local GPS capture ONLY for Places.
    final savedMedia = context.read<MediaGpsBloc>().state.savedAssets;
    if (savedMedia.isNotEmpty &&
        _selectedCategory.id == ScoreCategoryEntity.placeId) {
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
    return switch (_scoringMode) {
      ScoringMode.rubric => WeightedScoreCalculator.calculateOverall(
          ratings: _ratings,
          weights: _weights,
        ),
      ScoringMode.likert =>
        WeightedScoreCalculator.likertToOverallScore(_likertValue),
      ScoringMode.binary =>
        WeightedScoreCalculator.binaryToOverallScore(_isLiked),
    };
  }

  void _selectCategory(ScoreCategoryEntity category) {
    final savedMedia = context.read<MediaGpsBloc>().state.savedAssets;
    setState(() {
      _selectedCategory = category;
      _scoringMode = category.defaultScoringMode;
      if (!_mediaManuallySelected) {
        if (category.id == ScoreCategoryEntity.placeId &&
            savedMedia.isNotEmpty) {
          _attachedMedia = savedMedia.first;
        } else {
          _attachedMedia = null;
        }
      }
    });
  }

  Future<void> _openMediaCapture() async {
    final result = await Navigator.of(context).push<CapturedMediaAsset>(
      MaterialPageRoute<CapturedMediaAsset>(
        builder: (_) => const MediaCapturePreviewSheet(returnOnSave: true),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _attachedMedia = result;
        _mediaManuallySelected = true;
      });
    }
  }

  Future<void> _showAddCriterionDialog() async {
    final createdName = await showDialog<String>(
      context: context,
      builder: (_) => const _AddCriterionDialog(),
    );

    if (createdName != null && createdName.isNotEmpty && mounted) {
      final slug = createdName
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'^_+|_+$'), '');
      final id = slug.isEmpty
          ? 'criterion_${_criteria.length + 1}'
          : (_ratings.containsKey(slug)
              ? '${slug}_${_criteria.length + 1}'
              : slug);
      setState(() {
        _criteria.add(
          ScoreRubricCriterion(id: id, label: createdName, weight: 1.0),
        );
        _ratings[id] = 8.0;
        _weights[id] = 1.0;
      });
    }
  }

  Future<void> _showCreateCategoryDialog() async {
    final authUid = context.read<AuthBloc>().state.session?.uid;
    if (authUid == null) return;

    final result = await showDialog<_NewCategoryDraft>(
      context: context,
      builder: (_) => const _CreateScoreCategoryDialog(),
    );

    if (result != null && mounted) {
      context.read<ScoresBloc>().add(
            ScoreCategoryCreateRequested(
              name: result.name,
              icon: result.icon,
              colorHex: result.colorHex,
              defaultScoringMode: result.defaultScoringMode,
              actorUid: authUid,
            ),
          );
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
    final overall = _computedOverall;

    final Map<String, double> ratingsPayload;
    final Map<String, double> weightsPayload;
    int? likertPayload;
    bool? likedPayload;

    switch (_scoringMode) {
      case ScoringMode.rubric:
        ratingsPayload = Map<String, double>.from(_ratings);
        weightsPayload = Map<String, double>.from(_weights);
      case ScoringMode.likert:
        likertPayload = _likertValue;
        ratingsPayload = <String, double>{'likert': overall};
        weightsPayload = const <String, double>{'likert': 1.0};
      case ScoringMode.binary:
        likedPayload = _isLiked;
        ratingsPayload = <String, double>{'reaction': overall};
        weightsPayload = const <String, double>{'reaction': 1.0};
    }

    context.read<ScoresBloc>().add(
          ScoreCreateRequested(
            title: _titleController.text.trim(),
            categoryId: _selectedCategory.id,
            categoryLabel: _selectedCategory.name,
            categoryIcon: _selectedCategory.icon,
            scoringMode: _scoringMode,
            likertValue: likertPayload,
            isLiked: likedPayload,
            overallScore: overall,
            ratings: ratingsPayload,
            weights: weightsPayload,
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

  Widget _buildLiveScoreBanner(ThemeData theme, AppLocalizations l10n) {
    switch (_scoringMode) {
      case ScoringMode.rubric:
        final overall = _computedOverall;
        return Card(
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
        );
      case ScoringMode.likert:
        final stars = WeightedScoreCalculator.likertStars(_likertValue);
        final label = localizedLikertLabel(l10n, _likertValue);
        return Card(
          color: theme.colorScheme.secondaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.amber.shade600,
                  child: Text(
                    '$_likertValue/5',
                    style: const TextStyle(
                      color: Color(0xFF101828),
                      fontSize: 18,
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
                        stars,
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.amber.shade700,
                          letterSpacing: 1.5,
                        ),
                      ),
                      Text(
                        label,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      case ScoringMode.binary:
        final accentColor =
            _isLiked ? const Color(0xFF16A34A) : const Color(0xFFE11D48);
        return Card(
          color: accentColor.withValues(alpha: 0.14),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: accentColor,
                  child: Icon(
                    _isLiked
                        ? Icons.thumb_up_rounded
                        : Icons.thumb_down_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.scoresBinarySectionTitle,
                        style: theme.textTheme.labelMedium,
                      ),
                      Text(
                        _isLiked
                            ? l10n.scoresBinaryLikedBadge
                            : l10n.scoresBinaryDislikedBadge,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
    }
  }

  Widget _buildModeInputSection(ThemeData theme, AppLocalizations l10n) {
    switch (_scoringMode) {
      case ScoringMode.rubric:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.scoresRubricTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _showAddCriterionDialog,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.scoresAddCriterionAction),
                ),
              ],
            ),
            const SizedBox(height: 6),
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
                            value:
                                _weightOptions.contains(weight) ? weight : 1.0,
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
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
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
          ],
        );

      case ScoringMode.likert:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.scoresLikertSectionTitle,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...List<Widget>.generate(5, (index) {
              final value = 5 - index; // 5 (Excellent) down to 1 (Poor)
              final selected = _likertValue == value;
              final label = localizedLikertLabel(l10n, value);
              final stars = WeightedScoreCalculator.likertStars(value);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _likertValue = value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? theme.colorScheme.primaryContainer
                          : theme.colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: selected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.surfaceContainerHighest,
                          child: Text(
                            '$value',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: selected
                                  ? theme.colorScheme.onPrimary
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            label,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight:
                                  selected ? FontWeight.bold : FontWeight.w500,
                            ),
                          ),
                        ),
                        Text(
                          stars,
                          style: TextStyle(
                            color: selected
                                ? Colors.amber.shade700
                                : theme.colorScheme.outline,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        );

      case ScoringMode.binary:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.scoresBinarySectionTitle,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _BinaryVerdictCard(
                    icon: Icons.thumb_up_rounded,
                    label: l10n.scoresBinaryLike,
                    selected: _isLiked,
                    accentColor: const Color(0xFF16A34A),
                    onTap: () => setState(() => _isLiked = true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _BinaryVerdictCard(
                    icon: Icons.thumb_down_rounded,
                    label: l10n.scoresBinaryDislike,
                    selected: !_isLiked,
                    accentColor: const Color(0xFFE11D48),
                    onTap: () => setState(() => _isLiked = false),
                  ),
                ),
              ],
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return BlocConsumer<ScoresBloc, ScoresState>(
      listenWhen: (prev, curr) =>
          prev.lastCreatedCategory != curr.lastCreatedCategory &&
          curr.lastCreatedCategory != null,
      listener: (context, state) {
        final created = state.lastCreatedCategory;
        if (created != null) {
          _selectCategory(created);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.scoresCategorySavedMessage)),
          );
          context.read<ScoresBloc>().add(const ScoresFeedbackCleared());
        }
      },
      builder: (context, scoresState) {
        final allCategories = scoresState.allCategories;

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
                _buildLiveScoreBanner(theme, l10n),
                const SizedBox(height: 14),
                Text(
                  l10n.scoresCategorySectionTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ...allCategories.map((cat) {
                      final isSelected = _selectedCategory.id == cat.id;
                      final displayLabel = localizedCategoryLabel(
                        l10n,
                        categoryId: cat.id,
                        fallbackLabel: cat.name,
                      );
                      return ChoiceChip(
                        avatar: Icon(
                          scoreCategoryIconData(cat.icon),
                          size: 16,
                        ),
                        label: Text(displayLabel),
                        selected: isSelected,
                        onSelected: (_) => _selectCategory(cat),
                      );
                    }),
                    ActionChip(
                      avatar: const Icon(Icons.add_rounded, size: 16),
                      label: Text(l10n.scoresCategoryNewChip),
                      onPressed: _showCreateCategoryDialog,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.scoresModeLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<ScoringMode>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment<ScoringMode>(
                      value: ScoringMode.rubric,
                      icon: const Icon(Icons.tune_rounded, size: 16),
                      label: Text(l10n.scoresModeRubric),
                    ),
                    ButtonSegment<ScoringMode>(
                      value: ScoringMode.likert,
                      icon: const Icon(Icons.star_half_rounded, size: 16),
                      label: Text(l10n.scoresModeLikert),
                    ),
                    ButtonSegment<ScoringMode>(
                      value: ScoringMode.binary,
                      icon: const Icon(Icons.thumbs_up_down_outlined, size: 16),
                      label: Text(l10n.scoresModeBinary),
                    ),
                  ],
                  selected: <ScoringMode>{_scoringMode},
                  onSelectionChanged: (set) {
                    if (set.isNotEmpty) {
                      setState(() => _scoringMode = set.first);
                    }
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.scoresTitleLabel,
                    prefixIcon: Icon(
                      scoreCategoryIconData(_selectedCategory.icon),
                    ),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return l10n.scoresTitleError;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _buildModeInputSection(theme, l10n),
                const SizedBox(height: 14),
                // Optional Photo + GPS Privacy integration from Sprint 5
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
                            backgroundColor:
                                theme.colorScheme.secondaryContainer,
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
                          l10n.scoresOptionalPhotoHint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: TextButton(
                      onPressed: _openMediaCapture,
                      child: Text(
                        _attachedMedia != null
                            ? l10n.commonEdit
                            : l10n.commonAdd,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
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
                const SizedBox(height: 14),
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
      },
    );
  }
}

class _BinaryVerdictCard extends StatelessWidget {
  const _BinaryVerdictCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
        decoration: BoxDecoration(
          color: selected
              ? accentColor.withValues(alpha: 0.16)
              : theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? accentColor : theme.colorScheme.outlineVariant,
            width: selected ? 2.5 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 36,
              color: selected ? accentColor : theme.colorScheme.outline,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: selected ? accentColor : theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewCategoryDraft {
  const _NewCategoryDraft({
    required this.name,
    required this.icon,
    required this.colorHex,
    required this.defaultScoringMode,
  });

  final String name;
  final String icon;
  final String colorHex;
  final ScoringMode defaultScoringMode;
}

class _AddCriterionDialog extends StatefulWidget {
  const _AddCriterionDialog();

  @override
  State<_AddCriterionDialog> createState() => _AddCriterionDialogState();
}

class _AddCriterionDialogState extends State<_AddCriterionDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.scoresAddCriterionAction),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: l10n.scoresCriterionNameLabel,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () {
            final text = _controller.text.trim();
            if (text.isNotEmpty) {
              Navigator.of(context).pop(text);
            }
          },
          child: Text(l10n.commonAdd),
        ),
      ],
    );
  }
}

class _CreateScoreCategoryDialog extends StatefulWidget {
  const _CreateScoreCategoryDialog();

  @override
  State<_CreateScoreCategoryDialog> createState() =>
      _CreateScoreCategoryDialogState();
}

class _CreateScoreCategoryDialogState
    extends State<_CreateScoreCategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String _selectedIcon = 'podcasts';
  String _selectedColor = ScoreCategoryEntity.selectableColorHexes.first;
  ScoringMode _selectedDefaultMode = ScoringMode.likert;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(l10n.scoresCategoryCreateTitle),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: l10n.scoresCategoryNameLabel,
                  border: const OutlineInputBorder(),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return l10n.scoresCategoryNameError;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Text(
                l10n.scoresCategoryDefaultModeLabel,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: ScoringMode.values.map((mode) {
                  return ChoiceChip(
                    label: Text(localizedScoringModeLabel(l10n, mode)),
                    selected: _selectedDefaultMode == mode,
                    onSelected: (_) =>
                        setState(() => _selectedDefaultMode = mode),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.scoresCategoryIconLabel,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children:
                    ScoreCategoryEntity.selectableIconKeys.take(10).map((key) {
                  final active = _selectedIcon == key;
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _selectedIcon = key),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: active
                            ? scheme.primaryContainer
                            : scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                        border: active
                            ? Border.all(color: scheme.primary, width: 2)
                            : null,
                      ),
                      child: Icon(
                        scoreCategoryIconData(key),
                        size: 20,
                        color: active
                            ? scheme.onPrimaryContainer
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.scoresCategoryColorLabel,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ScoreCategoryEntity.selectableColorHexes.map((hex) {
                  final color = scoreCategoryColor(hex, scheme);
                  final active = _selectedColor == hex;
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => setState(() => _selectedColor = hex),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: active
                            ? Border.all(color: scheme.onSurface, width: 2.5)
                            : null,
                      ),
                      child: active
                          ? const Icon(
                              Icons.check,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(
                _NewCategoryDraft(
                  name: _nameController.text.trim(),
                  icon: _selectedIcon,
                  colorHex: _selectedColor,
                  defaultScoringMode: _selectedDefaultMode,
                ),
              );
            }
          },
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
