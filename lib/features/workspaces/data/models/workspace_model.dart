import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_entity.dart';

class WorkspaceModel extends WorkspaceEntity {
  const WorkspaceModel({
    required super.id,
    required super.name,
    required super.type,
    required super.ownerId,
    required super.memberIds,
    required super.baseCurrency,
    super.activeEditors,
    required super.createdBy,
    super.createdAt,
    required super.updatedBy,
    super.updatedAt,
    super.deletedBy,
    super.deletedAt,
    super.isDeleted,
    super.version,
  });

  factory WorkspaceModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return WorkspaceModel.fromMap(doc.id, doc.data() ?? <String, dynamic>{});
  }

  factory WorkspaceModel.fromMap(String docId, Map<String, dynamic> data) {
    final rawMembers = data['memberIds'];
    final memberIds = rawMembers is List
        ? rawMembers.whereType<String>().toList(growable: false)
        : const <String>[];

    final rawEditors = data['activeEditors'];
    final activeEditors = <String, DateTime>{};
    if (rawEditors is Map) {
      for (final entry in rawEditors.entries) {
        final key = entry.key;
        final val = entry.value;
        if (key is String && val is Timestamp) {
          activeEditors[key] = val.toDate();
        }
      }
    }

    return WorkspaceModel(
      id: (data['id'] as String?) ?? docId,
      name: (data['name'] as String?) ?? 'Workspace',
      type: WorkspaceType.fromString(data['type'] as String?),
      ownerId: (data['ownerId'] as String?) ?? '',
      memberIds: memberIds,
      baseCurrency: (data['baseCurrency'] as String?) ?? 'USD',
      activeEditors: activeEditors,
      createdBy: (data['createdBy'] as String?) ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedBy: (data['updatedBy'] as String?) ?? '',
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      deletedBy: data['deletedBy'] as String?,
      deletedAt: (data['deletedAt'] as Timestamp?)?.toDate(),
      isDeleted: data['isDeleted'] as bool? ?? false,
      version: (data['version'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toCreateFirestore() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'type': type.firestoreValue,
      'ownerId': ownerId,
      'memberIds': memberIds,
      'baseCurrency': baseCurrency,
      'activeEditors': <String, dynamic>{},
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
    required WorkspaceEntity workspace,
    required String actorUid,
  }) {
    return <String, dynamic>{
      'isDeleted': true,
      'deletedBy': actorUid,
      'deletedAt': FieldValue.serverTimestamp(),
      'updatedBy': actorUid,
      'updatedAt': FieldValue.serverTimestamp(),
      'version': workspace.version + 1,
    };
  }
}
