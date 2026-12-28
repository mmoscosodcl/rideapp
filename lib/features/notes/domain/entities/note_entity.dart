import 'package:equatable/equatable.dart';
import 'package:rideapp/features/notes/domain/entities/checklist_item.dart';

/// Domain entity representing `workspaces/{wsId}/notes/{noteId}` (Blueprint Section 3).
class NoteEntity extends Equatable {
  const NoteEntity({
    required this.id,
    required this.workspaceId,
    required this.title,
    this.content = '',
    this.isChecklist = false,
    this.checklistItems = const <ChecklistItem>[],
    this.colorIndex = 0,
    this.tags = const <String>[],
    this.mediaUrls = const <String>[],
    this.isPinned = false,
    this.isArchived = false,
    this.reminderAt,
    this.reminderSentAt,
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
  final String content;
  final bool isChecklist;
  final List<ChecklistItem> checklistItems;
  final int colorIndex;
  final List<String> tags;
  final List<String> mediaUrls;
  final bool isPinned;
  final bool isArchived;
  final DateTime? reminderAt;
  final DateTime? reminderSentAt;
  final String createdBy;
  final DateTime? createdAt;
  final String updatedBy;
  final DateTime? updatedAt;
  final String? deletedBy;
  final DateTime? deletedAt;
  final bool isDeleted;
  final int version;

  int get completedChecklistCount =>
      checklistItems.where((item) => item.isDone).length;

  NoteEntity copyWith({
    String? workspaceId,
    String? title,
    String? content,
    bool? isChecklist,
    List<ChecklistItem>? checklistItems,
    int? colorIndex,
    List<String>? tags,
    List<String>? mediaUrls,
    bool? isPinned,
    bool? isArchived,
    DateTime? reminderAt,
    bool clearReminderAt = false,
    DateTime? reminderSentAt,
    bool clearReminderSentAt = false,
    String? updatedBy,
    DateTime? updatedAt,
    String? deletedBy,
    DateTime? deletedAt,
    bool? isDeleted,
    int? version,
  }) {
    return NoteEntity(
      id: id,
      workspaceId: workspaceId ?? this.workspaceId,
      title: title ?? this.title,
      content: content ?? this.content,
      isChecklist: isChecklist ?? this.isChecklist,
      checklistItems: checklistItems ?? this.checklistItems,
      colorIndex: colorIndex ?? this.colorIndex,
      tags: tags ?? this.tags,
      mediaUrls: mediaUrls ?? this.mediaUrls,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      reminderAt: clearReminderAt ? null : (reminderAt ?? this.reminderAt),
      reminderSentAt: clearReminderSentAt
          ? null
          : (reminderSentAt ?? this.reminderSentAt),
      createdBy: createdBy,
      createdAt: createdAt,
      updatedBy: updatedBy ?? this.updatedBy,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedBy: deletedBy ?? this.deletedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      version: version ?? this.version,
    );
  }

  @override
  List<Object?> get props => [
        id,
        workspaceId,
        title,
        content,
        isChecklist,
        checklistItems,
        colorIndex,
        tags,
        mediaUrls,
        isPinned,
        isArchived,
        reminderAt,
        reminderSentAt,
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
