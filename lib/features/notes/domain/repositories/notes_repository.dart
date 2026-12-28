import 'package:rideapp/features/notes/domain/entities/checklist_item.dart';
import 'package:rideapp/features/notes/domain/entities/note_entity.dart';

/// Contract for workspace-scoped Notes CRUD, soft-deletes, and cross-workspace moves.
abstract class NotesRepository {
  Stream<List<NoteEntity>> watchNotes(String workspaceId);

  Future<NoteEntity> createNote({
    required String workspaceId,
    required String actorUid,
    required String title,
    String content = '',
    bool isChecklist = false,
    List<ChecklistItem> checklistItems = const <ChecklistItem>[],
    int colorIndex = 0,
    List<String> tags = const <String>[],
    bool isPinned = false,
    DateTime? reminderAt,
  });

  Future<void> updateNote({
    required NoteEntity note,
    required String actorUid,
  });

  Future<void> softDeleteNote({
    required NoteEntity note,
    required String actorUid,
  });

  Future<NoteEntity> moveNoteToWorkspace({
    required NoteEntity note,
    required String targetWorkspaceId,
    required String actorUid,
  });
}
