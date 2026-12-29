import 'package:equatable/equatable.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/scores/domain/entities/score_category_entity.dart';

export 'package:rideapp/features/scores/domain/entities/score_category_entity.dart';

/// Visibility scopes defined in Blueprint Section 2.D & Section 3.
enum ScoreVisibility {
  private('private'),
  group('group'),
  public('public');

  const ScoreVisibility(this.firestoreValue);

  final String firestoreValue;

  static ScoreVisibility fromString(String? value) {
    final normalized = value?.toLowerCase();
    return ScoreVisibility.values.firstWhere(
      (v) => v.firestoreValue == normalized,
      orElse: () => ScoreVisibility.group,
    );
  }
}

/// Weighted rubric criterion used when creating a multi-category score.
class ScoreRubricCriterion extends Equatable {
  const ScoreRubricCriterion({
    required this.id,
    required this.label,
    this.weight = 1.0,
  });

  final String id;
  final String label;
  final double weight;

  /// Default rider rubric criteria (used alongside any workspace score categories).
  static const List<ScoreRubricCriterion> defaultCriteria =
      <ScoreRubricCriterion>[
    ScoreRubricCriterion(
      id: 'route_quality',
      label: 'Route Quality',
      weight: 2.0,
    ),
    ScoreRubricCriterion(
      id: 'scenery',
      label: 'Scenery & Views',
      weight: 1.5,
    ),
    ScoreRubricCriterion(
      id: 'safety',
      label: 'Safety & Surface',
      weight: 1.5,
    ),
    ScoreRubricCriterion(
      id: 'pit_stops',
      label: 'Coffee & Pit Stops',
      weight: 1.0,
    ),
  ];

  @override
  List<Object?> get props => [id, label, weight];
}

/// Domain entity representing `workspaces/{wsId}/scores/{scoreId}` and
/// sanitized `public_scores/{scoreId}` projections.
class ScoreEntity extends Equatable {
  const ScoreEntity({
    required this.id,
    required this.workspaceId,
    required this.title,
    this.categoryId = ScoreCategoryEntity.placeId,
    this.categoryLabel = 'Place',
    this.categoryIcon = 'place',
    this.scoringMode = ScoringMode.rubric,
    this.likertValue,
    this.isLiked,
    required this.overallScore,
    required this.ratings,
    this.weights = const <String, double>{},
    this.review,
    required this.visibility,
    this.photoCleanUrl,
    this.photoWatermarkedUrl,
    this.location,
    this.authorDisplayName = 'Rider',
    required this.createdBy,
    this.createdAt,
    required this.updatedBy,
    this.updatedAt,
    this.deletedBy,
    this.deletedAt,
    this.isDeleted = false,
    this.version = 1,
  });

  final String id;
  final String workspaceId;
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
  final String createdBy;
  final DateTime? createdAt;
  final String updatedBy;
  final DateTime? updatedAt;
  final String? deletedBy;
  final DateTime? deletedAt;
  final bool isDeleted;
  final int version;

  String get publicShareUrl => 'https://rideapp-mmoscoso.web.app/s/$id';

  String get deepLinkPath => '/s/$id';

  /// Denormalized category display name (works for both built-in and custom user categories).
  String get effectiveCategoryLabel {
    final trimmed = categoryLabel.trim();
    if (trimmed.isNotEmpty) return trimmed;
    final builtIn = ScoreCategoryEntity.findBuiltInById(categoryId);
    if (builtIn != null) return builtIn.name;
    return formatCriterionLabel(categoryId);
  }

  /// Normalized 1..5 Likert rating for `ScoringMode.likert`.
  int get effectiveLikertValue {
    final raw = likertValue ?? (overallScore / 2.0).round();
    return raw.clamp(1, 5);
  }

  /// Normalized boolean verdict for `ScoringMode.binary`.
  bool get effectiveIsLiked => isLiked ?? (overallScore >= 5.5);

  /// Best available display photo (prefers watermarked derivative for sharing).
  String? get preferredDisplayPhoto {
    final wm = photoWatermarkedUrl?.trim();
    if (wm != null && wm.isNotEmpty) return wm;
    final clean = photoCleanUrl?.trim();
    if (clean != null && clean.isNotEmpty) return clean;
    return null;
  }

  /// Resolves a human-friendly label for a rubric key.
  static String formatCriterionLabel(String key) {
    for (final c in ScoreRubricCriterion.defaultCriteria) {
      if (c.id == key) return c.label;
    }
    return key
        .split(RegExp(r'[_\-]+'))
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }

  @override
  List<Object?> get props => [
        id,
        workspaceId,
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
        createdBy,
        createdAt,
        updatedBy,
        updatedAt,
        deletedBy,
        deletedAt,
        isDeleted,
        version,
      ];
}
