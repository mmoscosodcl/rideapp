import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/scores/data/models/score_category_model.dart';
import 'package:rideapp/features/scores/data/models/score_model.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';
import 'package:rideapp/features/scores/domain/repositories/scores_repository.dart';

class FirebaseScoresRepository implements ScoresRepository {
  FirebaseScoresRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _workspaceScoresRef(
    String workspaceId,
  ) {
    return _firestore
        .collection('workspaces')
        .doc(workspaceId)
        .collection('scores');
  }

  CollectionReference<Map<String, dynamic>> _workspaceCategoriesRef(
    String workspaceId,
  ) {
    return _firestore
        .collection('workspaces')
        .doc(workspaceId)
        .collection('categories');
  }

  CollectionReference<Map<String, dynamic>> get _publicScoresRef =>
      _firestore.collection('public_scores');

  @override
  Stream<List<ScoreEntity>> watchWorkspaceScores(String workspaceId) {
    return _workspaceScoresRef(workspaceId).snapshots().map((snapshot) {
      final list = snapshot.docs
          .map(
            (doc) => ScoreModel.fromFirestore(
              doc,
              workspaceId: workspaceId,
            ),
          )
          .where((s) => !s.isDeleted)
          .toList();
      list.sort(
        (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
      );
      return list;
    });
  }

  @override
  Stream<List<ScoreEntity>> watchPublicScores() {
    return _publicScoresRef.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map(ScoreModel.fromPublicFirestore)
          .where((s) => !s.isDeleted)
          .toList();
      list.sort(
        (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
      );
      return list;
    });
  }

  @override
  Stream<List<ScoreCategoryEntity>> watchWorkspaceScoreCategories(
    String workspaceId,
  ) {
    return _workspaceCategoriesRef(workspaceId)
        .where('type', isEqualTo: 'score')
        .snapshots()
        .map((snapshot) {
      final custom = snapshot.docs
          .map(
            (doc) => ScoreCategoryModel.fromFirestore(
              doc,
              workspaceId: workspaceId,
            ),
          )
          .where((c) => !c.isDeleted)
          .toList();
      custom.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      return custom;
    });
  }

  @override
  Future<ScoreCategoryEntity> createScoreCategory({
    required String workspaceId,
    required String name,
    required String icon,
    required String colorHex,
    required ScoringMode defaultScoringMode,
    required String actorUid,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty || trimmedName.length > 60) {
      throw const ValidationFailure(
        'Category name must be between 1 and 60 characters.',
      );
    }

    final docRef = _workspaceCategoriesRef(workspaceId).doc();
    final now = DateTime.now();
    final model = ScoreCategoryModel(
      id: docRef.id,
      workspaceId: workspaceId,
      name: trimmedName,
      icon: icon.trim().isEmpty ? 'category' : icon.trim(),
      colorHex: colorHex.trim().isEmpty ? '#475569' : colorHex.trim(),
      defaultScoringMode: defaultScoringMode,
      isBuiltIn: false,
      sortOrder: 100,
      createdBy: actorUid,
      createdAt: now,
    );

    await docRef.set(model.toCreateFirestore(actorUid: actorUid));
    return model;
  }

  @override
  Future<ScoreEntity?> getPublicScoreById(
    String scoreId, {
    String? fallbackWorkspaceId,
  }) async {
    final publicDoc = await _publicScoresRef.doc(scoreId).get();
    if (publicDoc.exists) {
      return ScoreModel.fromPublicFirestore(publicDoc);
    }

    if (fallbackWorkspaceId != null && fallbackWorkspaceId.isNotEmpty) {
      final wsDoc =
          await _workspaceScoresRef(fallbackWorkspaceId).doc(scoreId).get();
      if (wsDoc.exists) {
        final score = ScoreModel.fromFirestore(
          wsDoc,
          workspaceId: fallbackWorkspaceId,
        );
        if (!score.isDeleted) {
          return score;
        }
      }
    }
    return null;
  }

  @override
  Future<ScoreEntity> createScore({
    required String workspaceId,
    required String title,
    String categoryId = ScoreCategoryEntity.placeId,
    String categoryLabel = 'Place',
    String categoryIcon = 'place',
    ScoringMode scoringMode = ScoringMode.rubric,
    int? likertValue,
    bool? isLiked,
    required double overallScore,
    required Map<String, double> ratings,
    required Map<String, double> weights,
    String? review,
    required ScoreVisibility visibility,
    String? photoCleanUrl,
    String? photoWatermarkedUrl,
    SpatialMetadata? location,
    required String authorDisplayName,
    required String actorUid,
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      throw const ValidationFailure('Score title cannot be empty.');
    }
    if (ratings.isEmpty) {
      throw const ValidationFailure('Provide at least one rating value.');
    }

    final docRef = _workspaceScoresRef(workspaceId).doc();
    final now = DateTime.now();
    final normalizedCategoryId = categoryId.trim().isEmpty
        ? ScoreCategoryEntity.placeId
        : categoryId.trim();
    final normalizedCategoryLabel = categoryLabel.trim().isEmpty
        ? ScoreEntity.formatCriterionLabel(normalizedCategoryId)
        : categoryLabel.trim();
    final normalizedCategoryIcon =
        categoryIcon.trim().isEmpty ? 'category' : categoryIcon.trim();

    final model = ScoreModel(
      id: docRef.id,
      workspaceId: workspaceId,
      title: trimmedTitle,
      categoryId: normalizedCategoryId,
      categoryLabel: normalizedCategoryLabel,
      categoryIcon: normalizedCategoryIcon,
      scoringMode: scoringMode,
      likertValue: scoringMode == ScoringMode.likert ? likertValue : null,
      isLiked: scoringMode == ScoringMode.binary ? isLiked : null,
      overallScore: overallScore.clamp(1.0, 10.0),
      ratings: ratings,
      weights: weights,
      review: review?.trim(),
      visibility: visibility,
      photoCleanUrl: photoCleanUrl,
      photoWatermarkedUrl: photoWatermarkedUrl,
      location: location,
      authorDisplayName: authorDisplayName.trim().isEmpty
          ? 'Rider'
          : authorDisplayName.trim(),
      createdBy: actorUid,
      createdAt: now,
      updatedBy: actorUid,
      updatedAt: now,
      version: 1,
    );

    await docRef.set(model.toCreateFirestore());
    return model;
  }

  @override
  Future<void> softDeleteScore({
    required ScoreEntity score,
    required String actorUid,
  }) async {
    await _workspaceScoresRef(score.workspaceId).doc(score.id).update(
          ScoreModel.toSoftDeleteFirestore(
            score: score,
            actorUid: actorUid,
          ),
        );
  }
}
