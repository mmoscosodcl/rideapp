import 'package:equatable/equatable.dart';
import 'package:rideapp/features/notes/domain/entities/checklist_item.dart';
import 'package:rideapp/features/notes/domain/entities/note_entity.dart';

abstract class NotesEvent extends Equatable {
  const NotesEvent();

  @override
  List<Object?> get props => [];
}

class NotesWorkspaceSubscribed extends NotesEvent {
  const NotesWorkspaceSubscribed(this.workspaceId);

  final String workspaceId;

  @override
  List<Object?> get props => [workspaceId];
}

class NotesCleared extends NotesEvent {
  const NotesCleared();
}

class NotesStreamUpdated extends NotesEvent {
  const NotesStreamUpdated(this.notes);

  final List<NoteEntity> notes;

  @override
  List<Object?> get props => [notes];
}

class NotesSearchChanged extends NotesEvent {
  const NotesSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

class NotesTagFilterChanged extends NotesEvent {
  const NotesTagFilterChanged(this.tag);

  final String? tag;

  @override
  List<Object?> get props => [tag];
}

class NotesArchivedFilterToggled extends NotesEvent {
  const NotesArchivedFilterToggled(this.showArchived);

  final bool showArchived;

  @override
  List<Object?> get props => [showArchived];
}

class NoteCreateRequested extends NotesEvent {
  const NoteCreateRequested({
    required this.workspaceId,
    required this.actorUid,
    required this.title,
    this.content = '',
    this.isChecklist = false,
    this.checklistItems = const <ChecklistItem>[],
    this.colorIndex = 0,
    this.tags = const <String>[],
    this.isPinned = false,
    this.reminderAt,
  });

  final String workspaceId;
  final String actorUid;
  final String title;
  final String content;
  final bool isChecklist;
  final List<ChecklistItem> checklistItems;
  final int colorIndex;
  final List<String> tags;
  final bool isPinned;
  final DateTime? reminderAt;

  @override
  List<Object?> get props => [
        workspaceId,
        actorUid,
        title,
        content,
        isChecklist,
        checklistItems,
        colorIndex,
        tags,
        isPinned,
        reminderAt,
      ];
}

class NoteUpdateRequested extends NotesEvent {
  const NoteUpdateRequested({
    required this.note,
    required this.actorUid,
  });

  final NoteEntity note;
  final String actorUid;

  @override
  List<Object?> get props => [note, actorUid];
}

class NoteChecklistItemToggled extends NotesEvent {
  const NoteChecklistItemToggled({
    required this.note,
    required this.itemId,
    required this.actorUid,
  });

  final NoteEntity note;
  final String itemId;
  final String actorUid;

  @override
  List<Object?> get props => [note, itemId, actorUid];
}

class NoteSoftDeleteRequested extends NotesEvent {
  const NoteSoftDeleteRequested({
    required this.note,
    required this.actorUid,
  });

  final NoteEntity note;
  final String actorUid;

  @override
  List<Object?> get props => [note, actorUid];
}

class NoteMoveToWorkspaceRequested extends NotesEvent {
  const NoteMoveToWorkspaceRequested({
    required this.note,
    required this.targetWorkspaceId,
    required this.actorUid,
  });

  final NoteEntity note;
  final String targetWorkspaceId;
  final String actorUid;

  @override
  List<Object?> get props => [note, targetWorkspaceId, actorUid];
}

class NotesFeedbackCleared extends NotesEvent {
  const NotesFeedbackCleared();
}
