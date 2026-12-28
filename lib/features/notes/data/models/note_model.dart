import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/features/notes/domain/entities/checklist_item.dart';
import 'package:rideapp/features/notes/domain/entities/note_entity.dart';

class NoteModel extends NoteEntity {
  const NoteModel({
    required super.id,
    required super.workspaceId,
    required super.title,
    super.content,
    super.isChecklist,
    super.checklistItems,
    super.colorIndex,
    super.tags,
    super.mediaUrls,
    super.isPinned,
    super.isArchived,
    super.reminderAt,
    super.reminderSentAt,
    required super.createdBy,
    super.createdAt,
    required super.updatedBy,
    super.updatedAt,
    super.deletedBy,
    super.deletedAt,
    super.isDeleted,
    super.version,
  });

  factory NoteModel.fromEntity(NoteEntity entity) {
    return NoteModel(
      id: entity.id,
      workspaceId: entity.workspaceId,
      title: entity.title,
      content: entity.content,
      isChecklist: entity.isChecklist,
      checklistItems: entity.checklistItems,
      colorIndex: entity.colorIndex,
      tags: entity.tags,
      mediaUrls: entity.mediaUrls,
      isPinned: entity.isPinned,
      isArchived: entity.isArchived,
      reminderAt: entity.reminderAt,
      reminderSentAt: entity.reminderSentAt,
      createdBy: entity.createdBy,
      createdAt: entity.createdAt,
      updatedBy: entity.updatedBy,
      updatedAt: entity.updatedAt,
      deletedBy: entity.deletedBy,
      deletedAt: entity.deletedAt,
      isDeleted: entity.isDeleted,
      version: entity.version,
    );
  }

  factory NoteModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return NoteModel.fromMap(doc.id, doc.data() ?? <String, dynamic>{});
  }

  factory NoteModel.fromMap(String docId, Map<String, dynamic> data) {
    final rawChecklist = data['checklistItems'];
    final checklistItems = rawChecklist is List
        ? rawChecklist
            .whereType<Map>()
            .map((m) => ChecklistItem.fromMap(Map<String, dynamic>.from(m)))
            .toList(growable: false)
        : const <ChecklistItem>[];

    final rawTags = data['tags'];
    final tags = rawTags is List
        ? rawTags.whereType<String>().where((t) => t.isNotEmpty).toList()
        : const <String>[];

    final rawMedia = data['mediaUrls'];
    final mediaUrls = rawMedia is List
        ? rawMedia.whereType<String>().toList()
        : const <String>[];

    return NoteModel(
      id: (data['id'] as String?) ?? docId,
      workspaceId: (data['workspaceId'] as String?) ?? '',
      title: (data['title'] as String?) ?? '',
      content: (data['content'] as String?) ?? '',
      isChecklist: data['isChecklist'] as bool? ?? false,
      checklistItems: checklistItems,
      colorIndex: (data['colorIndex'] as num?)?.toInt() ?? 0,
      tags: tags,
      mediaUrls: mediaUrls,
      isPinned: data['isPinned'] as bool? ?? false,
      isArchived: data['isArchived'] as bool? ?? false,
      reminderAt: (data['reminderAt'] as Timestamp?)?.toDate(),
      reminderSentAt: (data['reminderSentAt'] as Timestamp?)?.toDate(),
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
      'workspaceId': workspaceId,
      'title': title,
      'content': content,
      'isChecklist': isChecklist,
      'checklistItems': checklistItems.map((i) => i.toMap()).toList(),
      'colorIndex': colorIndex.clamp(0, 15),
      'tags': tags.where((t) => t.trim().isNotEmpty).toList(),
      'mediaUrls': mediaUrls,
      'isPinned': isPinned,
      'isArchived': isArchived,
      'reminderAt': reminderAt != null ? Timestamp.fromDate(reminderAt!) : null,
      'reminderSentAt': null,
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

  Map<String, dynamic> toUpdateFirestore({required String actorUid}) {
    return <String, dynamic>{
      'title': title,
      'content': content,
      'isChecklist': isChecklist,
      'checklistItems': checklistItems.map((i) => i.toMap()).toList(),
      'colorIndex': colorIndex.clamp(0, 15),
      'tags': tags.where((t) => t.trim().isNotEmpty).toList(),
      'mediaUrls': mediaUrls,
      'isPinned': isPinned,
      'isArchived': isArchived,
      'reminderAt': reminderAt != null ? Timestamp.fromDate(reminderAt!) : null,
      'reminderSentAt': reminderSentAt != null
          ? Timestamp.fromDate(reminderSentAt!)
          : null,
      'updatedBy': actorUid,
      'updatedAt': FieldValue.serverTimestamp(),
      'version': version + 1,
    };
  }

  static Map<String, dynamic> toSoftDeleteFirestore({
    required NoteEntity note,
    required String actorUid,
  }) {
    return <String, dynamic>{
      'isDeleted': true,
      'deletedBy': actorUid,
      'deletedAt': FieldValue.serverTimestamp(),
      'updatedBy': actorUid,
      'updatedAt': FieldValue.serverTimestamp(),
      'version': note.version + 1,
    };
  }
}
