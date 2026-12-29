import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';
import 'package:rideapp/features/scores/domain/services/weighted_score_calculator.dart';

/// Pure clean-text Markdown exporter for hybrid sharing (Blueprint Section 2.D
/// + Sprint 8 "Score Everything" custom categories & 3 scoring modes).
class ScoreMarkdownExporter {
  const ScoreMarkdownExporter._();

  static String export(ScoreEntity score) {
    final buffer = StringBuffer()
      ..writeln('# ${score.title}')
      ..writeln('**Category:** ${score.effectiveCategoryLabel}');

    switch (score.scoringMode) {
      case ScoringMode.rubric:
        buffer.writeln(
          '**Overall Score:** ${score.overallScore.toStringAsFixed(1)} / 10.0 ⭐',
        );
      case ScoringMode.likert:
        final lv = score.effectiveLikertValue;
        final stars = WeightedScoreCalculator.likertStars(lv);
        final label = WeightedScoreCalculator.likertLabelEn(lv);
        buffer.writeln('**Rating:** $stars $lv / 5 — $label');
      case ScoringMode.binary:
        final verdict = score.effectiveIsLiked ? '👍 Liked' : '👎 Disliked';
        buffer.writeln('**Verdict:** $verdict');
    }

    buffer.writeln('**By:** ${score.authorDisplayName}');

    final loc = score.location;
    if (loc != null && loc.privacy != GpsPrivacy.stripped) {
      final locationSummary = loc.addressText ?? loc.formattedCoordinates;
      if (locationSummary != null && locationSummary.isNotEmpty) {
        buffer.writeln('**Location:** $locationSummary');
      }
    }

    if (score.scoringMode == ScoringMode.rubric && score.ratings.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('## Category Breakdown');
      for (final entry in score.ratings.entries) {
        final label = ScoreEntity.formatCriterionLabel(entry.key);
        final weight = score.weights[entry.key] ?? 1.0;
        final weightTag =
            weight == 1.0 ? '' : ' (${weight.toStringAsFixed(1)}x)';
        buffer.writeln(
          '- **$label**$weightTag: ${entry.value.toStringAsFixed(1)} / 10.0',
        );
      }
    }

    final review = score.review?.trim();
    if (review != null && review.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('> $review');
    }

    buffer.writeln();
    if (score.visibility == ScoreVisibility.public) {
      buffer.writeln('🔗 ${score.publicShareUrl}');
    }
    buffer.write('_Shared via rideapp_');

    return buffer.toString();
  }
}
