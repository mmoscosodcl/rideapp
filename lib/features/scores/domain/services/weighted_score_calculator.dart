import 'package:rideapp/core/errors/failures.dart';

/// Pure weighted scoring rubric engine (Blueprint Section 2.D).
///
/// Computes a standardized `1.0 - 10.0` overall score across category ratings
/// and custom per-category weights, clamped to `[1.0, 10.0]` and rounded to 0.1.
class WeightedScoreCalculator {
  const WeightedScoreCalculator._();

  static const double minScore = 1.0;
  static const double maxScore = 10.0;
  static const int minLikert = 1;
  static const int maxLikert = 5;

  /// Converts a 5-point Likert rating (`1..5`) onto the standardized
  /// `1.0 - 10.0` overall score scale (`2.0, 4.0, 6.0, 8.0, 10.0`).
  static double likertToOverallScore(int likertValue) {
    if (likertValue < minLikert || likertValue > maxLikert) {
      throw const ValidationFailure(
        'Likert rating must be an integer between 1 and 5.',
      );
    }
    return likertValue * 2.0;
  }

  /// Converts a Like / Dislike verdict onto the standardized `1.0 - 10.0` scale.
  static double binaryToOverallScore(bool isLiked) {
    return isLiked ? maxScore : minScore;
  }

  /// Human-readable English Likert semantic label for Markdown/fallback export.
  static String likertLabelEn(int likertValue) {
    return switch (likertValue.clamp(minLikert, maxLikert)) {
      1 => 'Poor',
      2 => 'Fair',
      3 => 'Good',
      4 => 'Very Good',
      _ => 'Excellent',
    };
  }

  /// Visual 5-star bar (e.g. `★★★★☆`) for Likert Markdown export.
  static String likertStars(int likertValue) {
    final filled = likertValue.clamp(minLikert, maxLikert);
    return '${'★' * filled}${'☆' * (maxLikert - filled)}';
  }

  static double calculateOverall({
    required Map<String, double> ratings,
    Map<String, double>? weights,
  }) {
    if (ratings.isEmpty) {
      throw const ValidationFailure('Provide at least one category rating.');
    }

    var weightedSum = 0.0;
    var totalWeight = 0.0;

    for (final entry in ratings.entries) {
      final rawRating = entry.value;
      if (!rawRating.isFinite) {
        throw ValidationFailure('Invalid rating for ${entry.key}.');
      }
      final clampedRating = rawRating.clamp(minScore, maxScore).toDouble();
      final weight = weights?[entry.key] ?? 1.0;
      if (!weight.isFinite || weight < 0) {
        throw ValidationFailure('Invalid weight for ${entry.key}.');
      }
      if (weight == 0) continue;

      weightedSum += clampedRating * weight;
      totalWeight += weight;
    }

    if (totalWeight <= 0) {
      throw const ValidationFailure(
        'Total rubric weight must be greater than zero.',
      );
    }

    final raw = (weightedSum / totalWeight).clamp(minScore, maxScore);
    return (raw * 10).round() / 10.0;
  }
}
