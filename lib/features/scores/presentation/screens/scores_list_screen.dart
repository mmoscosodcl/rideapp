import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_bloc.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_event.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_state.dart';
import 'package:rideapp/features/scores/presentation/widgets/branded_score_card_widget.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_bloc.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_state.dart';

class ScoresListScreen extends StatelessWidget {
  const ScoresListScreen({super.key});

  void _openShareSheet(BuildContext context, ScoreEntity score) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => BrandedScoreShareSheet(score: score),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final currentUid = context.watch<AuthBloc>().state.session?.uid;

    return BlocConsumer<ScoresBloc, ScoresState>(
      listenWhen: (prev, curr) =>
          prev.errorMessage != curr.errorMessage ||
          prev.successMessage != curr.successMessage,
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.errorMessage!)),
          );
          context.read<ScoresBloc>().add(const ScoresFeedbackCleared());
        } else if (state.successMessage == 'score_saved') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.scoresSavedMessage)),
          );
          context.read<ScoresBloc>().add(const ScoresFeedbackCleared());
        }
      },
      builder: (context, scoresState) {
        return BlocBuilder<WorkspacesBloc, WorkspacesState>(
          builder: (context, wsState) {
            final workspace = wsState.activeWorkspace;
            final role = wsState.currentUserRole;
            final canCreate = role == null || role.canEditContent;
            final wsScores = scoresState.visibleWorkspaceScores(currentUid);
            final publicScores = scoresState.effectivePublicScores;

            return DefaultTabController(
              length: 2,
              child: Scaffold(
                appBar: AppBar(
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.scoresFeedTitle),
                      if (workspace != null)
                        Text(
                          workspace.name,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                  actions: [
                    IconButton(
                      tooltip: l10n.mediaGpsTitle,
                      icon: const Icon(Icons.add_a_photo_outlined),
                      onPressed: () => context.push('/media-gps'),
                    ),
                  ],
                  bottom: TabBar(
                    tabs: [
                      Tab(
                        icon: const Icon(Icons.workspaces_outline),
                        text: l10n.scoresTabWorkspace,
                      ),
                      Tab(
                        icon: const Icon(Icons.public),
                        text: l10n.scoresTabPublic,
                      ),
                    ],
                  ),
                ),
                floatingActionButton: (workspace != null && canCreate)
                    ? FloatingActionButton.extended(
                        onPressed: () => context.push(
                          '/workspaces/${workspace.id}/scores/new',
                        ),
                        icon: const Icon(Icons.star_rounded),
                        label: Text(l10n.scoresCreateAction),
                      )
                    : null,
                body: TabBarView(
                  children: [
                    _ScoresFeedList(
                      scores: wsScores,
                      emptyMessage: l10n.scoresEmptyWorkspace,
                      canDelete: canCreate,
                      onShare: (s) => _openShareSheet(context, s),
                      onOpenLanding: (s) => context.push(s.deepLinkPath),
                      onDelete: (s) {
                        if (currentUid == null) return;
                        context.read<ScoresBloc>().add(
                              ScoreSoftDeleted(score: s, actorUid: currentUid),
                            );
                      },
                    ),
                    _ScoresFeedList(
                      scores: publicScores,
                      emptyMessage: l10n.scoresEmptyPublic,
                      canDelete: false,
                      onShare: (s) => _openShareSheet(context, s),
                      onOpenLanding: (s) => context.push(s.deepLinkPath),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ScoresFeedList extends StatelessWidget {
  const _ScoresFeedList({
    required this.scores,
    required this.emptyMessage,
    required this.canDelete,
    required this.onShare,
    required this.onOpenLanding,
    this.onDelete,
  });

  final List<ScoreEntity> scores;
  final String emptyMessage;
  final bool canDelete;
  final void Function(ScoreEntity score) onShare;
  final void Function(ScoreEntity score) onOpenLanding;
  final void Function(ScoreEntity score)? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    if (scores.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.star_outline_rounded,
                size: 48,
                color: theme.colorScheme.outline,
              ),
              const SizedBox(height: 12),
              Text(emptyMessage, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: scores.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final score = scores[index];
        final photoPath = score.preferredDisplayPhoto;
        final hasLocalThumb = photoPath != null &&
            !photoPath.startsWith('http') &&
            File(photoPath).existsSync();
        final loc = score.location;
        final locationLabel = (loc != null && loc.privacy != GpsPrivacy.stripped)
            ? (loc.addressText ?? loc.formattedCoordinates)
            : null;

        final visibilityIcon = switch (score.visibility) {
          ScoreVisibility.private => Icons.lock_outline,
          ScoreVisibility.group => Icons.group_outlined,
          ScoreVisibility.public => Icons.public,
        };

        return Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onShare(score),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (hasLocalThumb)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(
                            File(photoPath),
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                          ),
                        )
                      else
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.route_rounded,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              score.title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'By ${score.authorDisplayName}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (locationLabel != null) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.place_outlined,
                                    size: 14,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      locationLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelSmall,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade600,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          score.overallScore.toStringAsFixed(1),
                          style: const TextStyle(
                            color: Color(0xFF101828),
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (score.review != null &&
                      score.review!.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      score.review!.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Chip(
                        visualDensity: VisualDensity.compact,
                        avatar: Icon(visibilityIcon, size: 15),
                        label: Text(
                          score.visibility.firestoreValue.toUpperCase(),
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                      ...score.ratings.entries.take(3).map(
                            (e) => Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text(
                                '${ScoreEntity.formatCriterionLabel(e.key)}: ${e.value.toStringAsFixed(1)}',
                                style: theme.textTheme.labelSmall,
                              ),
                            ),
                          ),
                    ],
                  ),
                  const Divider(height: 18),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        TextButton.icon(
                          onPressed: () => onOpenLanding(score),
                          icon: const Icon(Icons.public_rounded, size: 18),
                          label: Text(l10n.scoresOpenPublicLinkAction),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => onShare(score),
                          icon: const Icon(Icons.share_outlined, size: 18),
                          label: Text(l10n.shareCardAction),
                        ),
                        if (canDelete && onDelete != null)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: () => onDelete!(score),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
