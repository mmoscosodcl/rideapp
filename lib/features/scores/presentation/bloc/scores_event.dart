import 'package:equatable/equatable.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';

sealed class ScoresEvent extends Equatable {
  const ScoresEvent();

  @override
  List<Object?> get props => [];
}

final class ScoresWorkspaceSubscribed extends ScoresEvent {
  const ScoresWorkspaceSubscribed(this.workspaceId);

  final String workspaceId;

  @override
  List<Object?> get props => [workspaceId];
}

final class ScoresCleared extends ScoresEvent {
  const ScoresCleared();
}

final class ScoreCreateRequested extends ScoresEvent {
  const ScoreCreateRequested({
    required this.title,
    this.categoryId = ScoreCategoryEntity.placeId,
    this.categoryLabel = 'Place',
    this.categoryIcon = 'place',
    this.scoringMode = ScoringMode.rubric,
    this.likertValue,
    this.isLiked,
    required this.overallScore,
    required this.ratings,
    required this.weights,
    this.review,
    required this.visibility,
    this.photoCleanUrl,
    this.photoWatermarkedUrl,
    this.location,
    required this.authorDisplayName,
    required this.actorUid,
  });

  final String title;
  final String categoryId;
  final String categoryLabel;
  final String categoryIcon;
  final ScoringMode scoringMode;
  final int? likertValue;
  final bool? isLiked;
  final double overallScore;
  final Map<String, double> ratings;
  final Map<String, double> weights;
  final String? review;
  final ScoreVisibility visibility;
  final String? photoCleanUrl;
  final String? photoWatermarkedUrl;
  final SpatialMetadata? location;
  final String authorDisplayName;
  final String actorUid;

  @override
  List<Object?> get props => [
        title,
        categoryId,
        categoryLabel,
        categoryIcon,
        scoringMode,
        likertValue,
        isLiked,
        overallScore,
        ratings,
        weights,
        review,
        visibility,
        photoCleanUrl,
        photoWatermarkedUrl,
        location,
        authorDisplayName,
        actorUid,
      ];
}

final class ScoreCategoryCreateRequested extends ScoresEvent {
  const ScoreCategoryCreateRequested({
    required this.name,
    required this.icon,
    required this.colorHex,
    required this.defaultScoringMode,
    required this.actorUid,
  });

  final String name;
  final String icon;
  final String colorHex;
  final ScoringMode defaultScoringMode;
  final String actorUid;

  @override
  List<Object?> get props => [
        name,
        icon,
        colorHex,
        defaultScoringMode,
        actorUid,
      ];
}

final class ScoresCategoryFilterChanged extends ScoresEvent {
  const ScoresCategoryFilterChanged(this.categoryId);

  /// `null` means show all categories.
  final String? categoryId;

  @override
  List<Object?> get props => [categoryId];
}

final class ScoreSoftDeleted extends ScoresEvent {
  const ScoreSoftDeleted({
    required this.score,
    required this.actorUid,
  });

  final ScoreEntity score;
  final String actorUid;

  @override
  List<Object?> get props => [score, actorUid];
}

final class ScoresFeedbackCleared extends ScoresEvent {
  const ScoresFeedbackCleared();
}

final class ScoresWorkspaceListUpdated extends ScoresEvent {
  const ScoresWorkspaceListUpdated(this.scores);

  final List<ScoreEntity> scores;

  @override
  List<Object?> get props => [scores];
}

final class ScoresPublicListUpdated extends ScoresEvent {
  const ScoresPublicListUpdated(this.scores);

  final List<ScoreEntity> scores;

  @override
  List<Object?> get props => [scores];
}

final class ScoresCustomCategoriesUpdated extends ScoresEvent {
  const ScoresCustomCategoriesUpdated(this.categories);

  final List<ScoreCategoryEntity> categories;

  @override
  List<Object?> get props => [categories];
}

final class ScoresStreamFailed extends ScoresEvent {
  const ScoresStreamFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
