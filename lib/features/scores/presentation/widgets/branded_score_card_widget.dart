import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:rideapp/core/constants/app_constants.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/media_gps/presentation/widgets/watermarked_photo_frame.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';
import 'package:rideapp/features/scores/domain/services/score_markdown_exporter.dart';
import 'package:rideapp/features/scores/domain/services/weighted_score_calculator.dart';
import 'package:rideapp/features/scores/presentation/widgets/score_category_ui_helper.dart';
import 'package:share_plus/share_plus.dart';

/// Branded Score Card designed for both in-app display and rasterized PNG sharing
/// (Blueprint Section 2.D + Sprint 8 "Score Everything" 3-mode support).
class BrandedScoreCardWidget extends StatelessWidget {
  const BrandedScoreCardWidget({
    super.key,
    required this.score,
    this.boundaryKey,
  });

  final ScoreEntity score;
  final GlobalKey? boundaryKey;

  Widget _buildHeroPhoto(ThemeData theme) {
    final path = score.preferredDisplayPhoto;
    if (path != null && path.isNotEmpty) {
      if (path.startsWith('http://') || path.startsWith('https://')) {
        return Image.network(
          path,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallbackBanner(theme),
        );
      }
      final file = File(path);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallbackBanner(theme),
        );
      }
    }
    return _fallbackBanner(theme);
  }

  Widget _fallbackBanner(ThemeData theme) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.tertiary,
          ],
        ),
      ),
      child: Center(
        child: Icon(
          scoreCategoryIconData(score.categoryIcon),
          size: 64,
          color: Colors.white54,
        ),
      ),
    );
  }

  Widget _buildTopRightBadge() {
    switch (score.scoringMode) {
      case ScoringMode.rubric:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.amber.shade600,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.star_rounded,
                size: 18,
                color: Color(0xFF101828),
              ),
              const SizedBox(width: 4),
              Text(
                score.overallScore.toStringAsFixed(1),
                style: const TextStyle(
                  color: Color(0xFF101828),
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Text(
                ' / 10',
                style: TextStyle(
                  color: Color(0xFF101828),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      case ScoringMode.likert:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.amber.shade600,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.star_rounded,
                size: 18,
                color: Color(0xFF101828),
              ),
              const SizedBox(width: 4),
              Text(
                '${score.effectiveLikertValue}',
                style: const TextStyle(
                  color: Color(0xFF101828),
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Text(
                ' / 5',
                style: TextStyle(
                  color: Color(0xFF101828),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      case ScoringMode.binary:
        final liked = score.effectiveIsLiked;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: liked ? const Color(0xFF16A34A) : const Color(0xFFE11D48),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                liked ? Icons.thumb_up_rounded : Icons.thumb_down_rounded,
                size: 16,
                color: Colors.white,
              ),
              const SizedBox(width: 5),
              Text(
                liked ? 'LIKED' : 'DISLIKED',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        );
    }
  }

  Widget _buildRatingBody(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    switch (score.scoringMode) {
      case ScoringMode.rubric:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: score.ratings.entries.map((entry) {
            final label = ScoreEntity.formatCriterionLabel(entry.key);
            final weight = score.weights[entry.key] ?? 1.0;
            final value = entry.value.clamp(1.0, 10.0);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '$label (${weight.toStringAsFixed(1)}x)',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.90),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        value.toStringAsFixed(1),
                        style: const TextStyle(
                          color: Colors.amber,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: value / 10.0,
                      minHeight: 6,
                      color: Colors.amber.shade500,
                      backgroundColor: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );

      case ScoringMode.likert:
        final lv = score.effectiveLikertValue;
        final label = localizedLikertLabel(l10n, lv);
        final stars = WeightedScoreCalculator.likertStars(lv);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  stars,
                  style: const TextStyle(
                    color: Colors.amber,
                    fontSize: 18,
                    letterSpacing: 2,
                  ),
                ),
                Text(
                  '$lv / 5 • $label',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: List<Widget>.generate(5, (i) {
                final filled = i < lv;
                return Expanded(
                  child: Container(
                    height: 8,
                    margin: EdgeInsets.only(right: i < 4 ? 6 : 0),
                    decoration: BoxDecoration(
                      color: filled
                          ? Colors.amber.shade500
                          : Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 4),
          ],
        );

      case ScoringMode.binary:
        final liked = score.effectiveIsLiked;
        final accent =
            liked ? const Color(0xFF22C55E) : const Color(0xFFF43F5E);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              Icon(
                liked ? Icons.thumb_up_rounded : Icons.thumb_down_rounded,
                color: accent,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  liked
                      ? '${l10n.scoresBinaryLikedBadge} • ${l10n.scoresModeBinary}'
                      : '${l10n.scoresBinaryDislikedBadge} • ${l10n.scoresModeBinary}',
                  style: TextStyle(
                    color: accent,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final loc = score.location;
    final showLocation = loc != null &&
        loc.privacy != GpsPrivacy.stripped &&
        ((loc.addressText?.isNotEmpty ?? false) || loc.hasCoordinates);
    final categoryLabel = localizedCategoryLabel(
      l10n,
      categoryId: score.categoryId,
      fallbackLabel: score.effectiveCategoryLabel,
    );

    final cardContent = Container(
      decoration: BoxDecoration(
        color: const Color(0xFF101828),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 200,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _buildHeroPhoto(theme),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.15),
                          Colors.black.withValues(alpha: 0.80),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 14,
                  right: 128,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            scoreCategoryIconData(score.categoryIcon),
                            size: 14,
                            color: Colors.amber,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              '${AppConstants.appName} • ${categoryLabel.toUpperCase()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 14,
                  child: _buildTopRightBadge(),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        score.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'By ${score.authorDisplayName}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showLocation) ...[
                  Row(
                    children: [
                      const Icon(
                        Icons.place_outlined,
                        size: 15,
                        color: Colors.amber,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          loc.addressText ?? loc.formattedCoordinates!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                _buildRatingBody(context),
                if (score.review != null && score.review!.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    '"${score.review!.trim()}"',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.80),
                      fontSize: 12.5,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Divider(color: Colors.white.withValues(alpha: 0.14), height: 1),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        score.visibility == ScoreVisibility.public
                            ? score.publicShareUrl
                            : 'rideapp • Workspace Score',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 10,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'rideapp',
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (boundaryKey != null) {
      return RepaintBoundary(key: boundaryKey, child: cardContent);
    }
    return cardContent;
  }
}

/// Interactive bottom sheet showing the rasterizable [BrandedScoreCardWidget]
/// alongside Hybrid Sharing actions (PNG Share, Copy Markdown, Public Landing).
class BrandedScoreShareSheet extends StatefulWidget {
  const BrandedScoreShareSheet({
    super.key,
    required this.score,
  });

  final ScoreEntity score;

  @override
  State<BrandedScoreShareSheet> createState() => _BrandedScoreShareSheetState();
}

class _BrandedScoreShareSheetState extends State<BrandedScoreShareSheet> {
  final GlobalKey _cardBoundaryKey = GlobalKey();
  bool _isSharingPng = false;

  Future<void> _copyMarkdown() async {
    final l10n = AppLocalizations.of(context);
    final markdown = ScoreMarkdownExporter.export(widget.score);
    await Clipboard.setData(ClipboardData(text: markdown));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.scoresMarkdownCopied)),
    );
  }

  Future<void> _sharePngCard() async {
    setState(() => _isSharingPng = true);
    try {
      final pngBytes = await captureWatermarkedPngBytes(_cardBoundaryKey);
      final tempDir = await getTemporaryDirectory();
      final outFile = File(
        '${tempDir.path}${Platform.pathSeparator}rideapp_score_${widget.score.id}.png',
      );
      await outFile.writeAsBytes(pngBytes, flush: true);

      await Share.shareXFiles(
        [XFile(outFile.path, mimeType: 'image/png')],
        text: ScoreMarkdownExporter.export(widget.score),
        subject:
            '${widget.score.title} — ${widget.score.overallScore.toStringAsFixed(1)}/10',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PNG share error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSharingPng = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.shareCardAction,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            BrandedScoreCardWidget(
              score: widget.score,
              boundaryKey: _cardBoundaryKey,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _isSharingPng ? null : _sharePngCard,
                  icon: _isSharingPng
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.ios_share_rounded),
                  label: Text(l10n.scoresSharePngAction),
                ),
                FilledButton.tonalIcon(
                  onPressed: _copyMarkdown,
                  icon: const Icon(Icons.code_rounded),
                  label: Text(l10n.scoresCopyMarkdownAction),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.push(widget.score.deepLinkPath);
                  },
                  icon: const Icon(Icons.public_rounded),
                  label: Text(l10n.scoresOpenPublicLinkAction),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
