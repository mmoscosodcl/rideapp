import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/features/scores/domain/entities/score_category_entity.dart';

class ScoreCategoryModel extends ScoreCategoryEntity {
  const ScoreCategoryModel({
    required super.id,
    super.workspaceId,
    required super.name,
    super.icon,
    super.colorHex,
    super.defaultScoringMode,
    super.isBuiltIn,
    super.sortOrder,
    super.createdBy,
    super.createdAt,
    super.isDeleted,
  });

  factory ScoreCategoryModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    required String workspaceId,
  }) {
    final data = doc.data() ?? const <String, dynamic>{};
    return ScoreCategoryModel.fromMap(
      data,
      id: doc.id,
      workspaceId: workspaceId,
    );
  }

  factory ScoreCategoryModel.fromMap(
    Map<String, dynamic> data, {
    required String id,
    required String workspaceId,
  }) {
    final rawMode = data['defaultScoringMode'] as String?;
    return ScoreCategoryModel(
      id: (data['id'] as String?) ?? id,
      workspaceId: (data['workspaceId'] as String?) ?? workspaceId,
      name: (data['name'] as String?)?.trim() ?? 'Custom',
      icon: (data['icon'] as String?)?.trim().isNotEmpty == true
          ? (data['icon'] as String).trim()
          : 'category',
      colorHex: (data['colorHex'] as String?)?.trim().isNotEmpty == true
          ? (data['colorHex'] as String).trim()
          : '#475569',
      defaultScoringMode: rawMode != null
          ? ScoringMode.fromString(rawMode)
          : ScoringMode.likert,
      isBuiltIn: (data['isDefault'] as bool?) ?? false,
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 100,
      createdBy: data['createdBy'] as String?,
      createdAt: _parseDateTime(data['createdAt']),
      isDeleted: (data['isDeleted'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toCreateFirestore({required String actorUid}) {
    return <String, dynamic>{
      'id': id,
      'workspaceId': workspaceId,
      'name': name.trim(),
      'icon': icon.trim().isEmpty ? 'category' : icon.trim(),
      'colorHex': colorHex.trim().isEmpty ? '#475569' : colorHex.trim(),
      'type': 'score',
      'defaultScoringMode': defaultScoringMode.firestoreValue,
      'isDefault': false,
      'isArchived': false,
      'sortOrder': sortOrder,
      'createdBy': actorUid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedBy': actorUid,
      'updatedAt': FieldValue.serverTimestamp(),
      'isDeleted': false,
      'version': 1,
    };
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
