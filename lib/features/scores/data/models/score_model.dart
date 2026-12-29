import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';

class ScoreModel extends ScoreEntity {
  const ScoreModel({
    required super.id,
    required super.workspaceId,
    required super.title,
    super.categoryId,
    super.categoryLabel,
    super.categoryIcon,
    super.scoringMode,
    super.likertValue,
    super.isLiked,
    required super.overallScore,
    required super.ratings,
    super.weights,
    super.review,
    required super.visibility,
    super.photoCleanUrl,
    super.photoWatermarkedUrl,
    super.location,
    super.authorDisplayName,
    required super.createdBy,
    super.createdAt,
    required super.updatedBy,
    super.updatedAt,
    super.deletedBy,
    super.deletedAt,
    super.isDeleted,
    super.version,
  });

  factory ScoreModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    required String workspaceId,
  }) {
    final data = doc.data() ?? const <String, dynamic>{};
    return ScoreModel.fromMap(data, id: doc.id, workspaceId: workspaceId);
  }

  factory ScoreModel.fromPublicFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    final wsId = (data['workspaceId'] as String?) ?? 'public';
    final scoreId = (data['scoreId'] as String?) ?? doc.id;
    final photoUrl = data['photoUrl'] as String?;
    return ScoreModel.fromMap(
      <String, dynamic>{
        ...data,
        'id': scoreId,
        'workspaceId': wsId,
        'visibility': 'public',
        if (photoUrl != null && !data.containsKey('photoWatermarkedUrl'))
          'photoWatermarkedUrl': photoUrl,
        if (data['publishedAt'] != null && !data.containsKey('createdAt'))
          'createdAt': data['publishedAt'],
      },
      id: scoreId,
      workspaceId: wsId,
    );
  }

  factory ScoreModel.fromMap(
    Map<String, dynamic> data, {
    required String id,
    required String workspaceId,
  }) {
    final ratings = _parseDoubleMap(data['ratings']);
    final weights = _parseDoubleMap(data['weights']);
    final rawLoc = data['location'];
    SpatialMetadata? location;
    if (rawLoc is Map) {
      location = SpatialMetadata.fromMap(Map<String, dynamic>.from(rawLoc));
    }

    final categoryId = _nonEmpty(data['categoryId'] as String?) ??
        ScoreCategoryEntity.placeId;
    final builtIn = ScoreCategoryEntity.findBuiltInById(categoryId);
    final categoryLabel = _nonEmpty(data['categoryLabel'] as String?) ??
        builtIn?.name ??
        ScoreEntity.formatCriterionLabel(categoryId);
    final categoryIcon = _nonEmpty(data['categoryIcon'] as String?) ??
        builtIn?.icon ??
        'category';
    final scoringMode = ScoringMode.fromString(data['scoringMode'] as String?);
    final rawLikert = (data['likertValue'] as num?)?.toInt();
    final rawLiked = data['isLiked'] as bool?;

    return ScoreModel(
      id: (data['id'] as String?) ?? id,
      workspaceId: (data['workspaceId'] as String?) ?? workspaceId,
      title: (data['title'] as String?) ?? '',
      categoryId: categoryId,
      categoryLabel: categoryLabel,
      categoryIcon: categoryIcon,
      scoringMode: scoringMode,
      likertValue: rawLikert,
      isLiked: rawLiked,
      overallScore: (data['overallScore'] as num?)?.toDouble() ?? 5.0,
      ratings: ratings,
      weights: weights,
      review: _nonEmpty(data['review'] as String?),
      visibility: ScoreVisibility.fromString(data['visibility'] as String?),
      photoCleanUrl: _nonEmpty(data['photoCleanUrl'] as String?),
      photoWatermarkedUrl: _nonEmpty(data['photoWatermarkedUrl'] as String?),
      location: location,
      authorDisplayName:
          _nonEmpty(data['authorDisplayName'] as String?) ?? 'Rider',
      createdBy: (data['createdBy'] as String?) ?? '',
      createdAt: _parseDateTime(data['createdAt']),
      updatedBy: (data['updatedBy'] as String?) ?? '',
      updatedAt: _parseDateTime(data['updatedAt']),
      deletedBy: data['deletedBy'] as String?,
      deletedAt: _parseDateTime(data['deletedAt']),
      isDeleted: (data['isDeleted'] as bool?) ?? false,
      version: (data['version'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toCreateFirestore() {
    return <String, dynamic>{
      'id': id,
      'workspaceId': workspaceId,
      'title': title,
      'categoryId': categoryId,
      'categoryLabel': categoryLabel,
      'categoryIcon': categoryIcon,
      'scoringMode': scoringMode.firestoreValue,
      'likertValue': scoringMode == ScoringMode.likert ? likertValue : null,
      'isLiked': scoringMode == ScoringMode.binary ? isLiked : null,
      'overallScore': overallScore,
      'ratings': ratings,
      'weights': weights,
      'review': _nonEmpty(review),
      'visibility': visibility.firestoreValue,
      'photoCleanUrl': _nonEmpty(photoCleanUrl),
      'photoWatermarkedUrl': _nonEmpty(photoWatermarkedUrl),
      'location': location?.toFirestoreMap(),
      'authorDisplayName': authorDisplayName,
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedBy': updatedBy,
      'updatedAt': FieldValue.serverTimestamp(),
      'deletedBy': null,
      'deletedAt': null,
      'isDeleted': false,
      'version': 1,
    };
  }

  static Map<String, dynamic> toSoftDeleteFirestore({
    required ScoreEntity score,
    required String actorUid,
  }) {
    return <String, dynamic>{
      'updatedBy': actorUid,
      'updatedAt': FieldValue.serverTimestamp(),
      'deletedBy': actorUid,
      'deletedAt': FieldValue.serverTimestamp(),
      'isDeleted': true,
      'version': score.version + 1,
    };
  }

  static Map<String, double> _parseDoubleMap(dynamic raw) {
    final result = <String, double>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (key is String && value is num) {
          result[key] = value.toDouble();
        }
      });
    }
    return result;
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
