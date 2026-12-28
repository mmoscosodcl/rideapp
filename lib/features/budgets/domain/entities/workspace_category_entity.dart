import 'package:equatable/equatable.dart';

/// Domain entity representing `workspaces/{wsId}/categories/{categoryId}`.
class WorkspaceCategoryEntity extends Equatable {
  const WorkspaceCategoryEntity({
    required this.id,
    required this.workspaceId,
    required this.name,
    required this.icon,
    required this.colorHex,
    this.type = 'expense',
    this.isDefault = false,
    this.sortOrder = 0,
    required this.createdBy,
    this.createdAt,
  });

  final String id;
  final String workspaceId;
  final String name;
  final String icon;
  final String colorHex;
  final String type;
  final bool isDefault;
  final int sortOrder;
  final String createdBy;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [
        id,
        workspaceId,
        name,
        icon,
        colorHex,
        type,
        isDefault,
        sortOrder,
        createdBy,
        createdAt,
      ];
}
