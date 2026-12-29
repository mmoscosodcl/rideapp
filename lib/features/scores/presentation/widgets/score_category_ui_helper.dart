import 'package:flutter/material.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';

/// Shared UI helpers for rendering built-in & user-created score categories
/// and all three scoring modes (Rubric, 5-Point Likert, Like / Dislike).
IconData scoreCategoryIconData(String iconKey) {
  return switch (iconKey.trim().toLowerCase()) {
    'place' => Icons.place_outlined,
    'restaurant' => Icons.restaurant_outlined,
    'local_bar' => Icons.local_bar_outlined,
    'shopping_bag' => Icons.shopping_bag_outlined,
    'menu_book' => Icons.menu_book_outlined,
    'coffee' => Icons.coffee_outlined,
    'podcasts' => Icons.podcasts_outlined,
    'movie' => Icons.movie_outlined,
    'music_note' => Icons.music_note_outlined,
    'sports_esports' => Icons.sports_esports_outlined,
    'directions_bike' => Icons.directions_bike_outlined,
    'fitness_center' => Icons.fitness_center_outlined,
    'hotel' => Icons.hotel_outlined,
    'star' => Icons.star_outline_rounded,
    _ => Icons.category_outlined,
  };
}

Color scoreCategoryColor(String colorHex, ColorScheme scheme) {
  final cleaned = colorHex.trim().replaceFirst('#', '');
  if (cleaned.length == 6) {
    final parsed = int.tryParse('FF$cleaned', radix: 16);
    if (parsed != null) return Color(parsed);
  } else if (cleaned.length == 8) {
    final parsed = int.tryParse(cleaned, radix: 16);
    if (parsed != null) return Color(parsed);
  }
  return scheme.primary;
}

String localizedCategoryLabel(
  AppLocalizations l10n, {
  required String categoryId,
  required String fallbackLabel,
}) {
  return switch (categoryId.trim().toLowerCase()) {
    ScoreCategoryEntity.placeId => l10n.scoresCategoryPlace,
    ScoreCategoryEntity.foodId => l10n.scoresCategoryFood,
    ScoreCategoryEntity.drinkId => l10n.scoresCategoryDrink,
    ScoreCategoryEntity.productId => l10n.scoresCategoryProduct,
    ScoreCategoryEntity.bookId => l10n.scoresCategoryBook,
    ScoreCategoryEntity.otherId => l10n.scoresCategoryOther,
    _ => fallbackLabel.trim().isNotEmpty
        ? fallbackLabel.trim()
        : ScoreEntity.formatCriterionLabel(categoryId),
  };
}

String localizedLikertLabel(AppLocalizations l10n, int likertValue) {
  return switch (likertValue.clamp(1, 5)) {
    1 => l10n.scoresLikert1,
    2 => l10n.scoresLikert2,
    3 => l10n.scoresLikert3,
    4 => l10n.scoresLikert4,
    _ => l10n.scoresLikert5,
  };
}

String localizedScoringModeLabel(AppLocalizations l10n, ScoringMode mode) {
  return switch (mode) {
    ScoringMode.rubric => l10n.scoresModeRubric,
    ScoringMode.likert => l10n.scoresModeLikert,
    ScoringMode.binary => l10n.scoresModeBinary,
  };
}
