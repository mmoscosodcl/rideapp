import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/features/budgets/domain/entities/workspace_category_entity.dart';

class WorkspaceCategoryModel extends WorkspaceCategoryEntity {
  const WorkspaceCategoryModel({
    required super.id,
    required super.workspaceId,
    required super.name,
    required super.icon,
    required super.colorHex,
    super.type,
    super.isDefault,
    super.sortOrder,
    required super.createdBy,
    super.createdAt,
  });

  factory WorkspaceCategoryModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    required String workspaceId,
  }) {
    final data = doc.data() ?? const <String, dynamic>{};
    return WorkspaceCategoryModel(
      id: (data['id'] as String?) ?? doc.id,
      workspaceId: (data['workspaceId'] as String?) ?? workspaceId,
      name: (data['name'] as String?) ?? 'General',
      icon: (data['icon'] as String?) ?? 'category',
      colorHex: (data['colorHex'] as String?) ?? '#1E88E5',
      type: (data['type'] as String?) ?? 'expense',
      isDefault: (data['isDefault'] as bool?) ?? false,
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
      createdBy: (data['createdBy'] as String?) ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
