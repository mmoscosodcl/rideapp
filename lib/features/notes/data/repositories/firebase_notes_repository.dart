import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/notes/data/models/note_model.dart';
import 'package:rideapp/features/notes/domain/entities/checklist_item.dart';
import 'package:rideapp/features/notes/domain/entities/note_entity.dart';
import 'package:rideapp/features/notes/domain/repositories/notes_repository.dart';

class FirebaseNotesRepository implements NotesRepository {
  FirebaseNotesRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _notesRef(String workspaceId) =>
      _firestore.collection('workspaces').doc(workspaceId).collection('notes');

  @override
  Stream<List<NoteEntity>> watchNotes(String workspaceId) {
    return _notesRef(workspaceId).snapshots().map((snapshot) {
      final list = snapshot.docs
          .map(NoteModel.fromFirestore)
          .where((note) => !note.isDeleted)
          .toList();
      list.sort((a, b) {
        if (a.isPinned != b.isPinned) {
          return a.isPinned ? -1 : 1;
        }
        return (b.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0));
      });
      return list;
    });
  }

  @override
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
  }) async {
    final docRef = _notesRef(workspaceId).doc();
    final now = DateTime.now();

    final model = NoteModel(
      id: docRef.id,
      workspaceId: workspaceId,
      title: title.trim(),
      content: content,
      isChecklist: isChecklist,
      checklistItems: checklistItems,
      colorIndex: colorIndex,
      tags: tags.map((t) => t.trim()).where((t) => t.isNotEmpty).toList(),
      isPinned: isPinned,
      reminderAt: reminderAt,
      createdBy: actorUid,
      createdAt: now,
      updatedBy: actorUid,
      updatedAt: now,
      isDeleted: false,
      version: 1,
    );

    await docRef.set(model.toCreateFirestore());
    return model;
  }

  @override
  Future<void> updateNote({
    required NoteEntity note,
    required String actorUid,
  }) async {
    final model = NoteModel.fromEntity(note);
    await _notesRef(note.workspaceId)
        .doc(note.id)
        .update(model.toUpdateFirestore(actorUid: actorUid));
  }

  @override
  Future<void> softDeleteNote({
    required NoteEntity note,
    required String actorUid,
  }) async {
    await _notesRef(note.workspaceId).doc(note.id).update(
          NoteModel.toSoftDeleteFirestore(note: note, actorUid: actorUid),
        );
  }

  @override
  Future<NoteEntity> moveNoteToWorkspace({
    required NoteEntity note,
    required String targetWorkspaceId,
    required String actorUid,
  }) async {
    if (note.workspaceId == targetWorkspaceId) {
      throw const ValidationFailure('Note is already in this workspace.');
    }

    final destRef = _notesRef(targetWorkspaceId).doc();
    final srcRef = _notesRef(note.workspaceId).doc(note.id);
    final now = DateTime.now();

    final migrated = NoteModel(
      id: destRef.id,
      workspaceId: targetWorkspaceId,
      title: note.title,
      content: note.content,
      isChecklist: note.isChecklist,
      checklistItems: note.checklistItems,
      colorIndex: note.colorIndex,
      tags: note.tags,
      mediaUrls: note.mediaUrls,
      isPinned: note.isPinned,
      isArchived: note.isArchived,
      reminderAt: note.reminderAt,
      createdBy: actorUid,
      createdAt: now,
      updatedBy: actorUid,
      updatedAt: now,
      isDeleted: false,
      version: 1,
    );

    final batch = _firestore.batch();
    batch.set(destRef, migrated.toCreateFirestore());
    batch.update(
      srcRef,
      NoteModel.toSoftDeleteFirestore(note: note, actorUid: actorUid),
    );
    await batch.commit();
    return migrated;
  }
}
