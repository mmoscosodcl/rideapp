import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/notes/domain/entities/note_entity.dart';
import 'package:rideapp/features/notes/domain/repositories/notes_repository.dart';
import 'package:rideapp/features/notes/presentation/bloc/notes_event.dart';
import 'package:rideapp/features/notes/presentation/bloc/notes_state.dart';

class NotesBloc extends Bloc<NotesEvent, NotesState> {
  NotesBloc({required NotesRepository notesRepository})
      : _repository = notesRepository,
        super(const NotesState()) {
    on<NotesWorkspaceSubscribed>(_onWorkspaceSubscribed);
    on<NotesCleared>(_onCleared);
    on<NotesStreamUpdated>(_onStreamUpdated);
    on<NotesSearchChanged>(_onSearchChanged);
    on<NotesTagFilterChanged>(_onTagFilterChanged);
    on<NotesArchivedFilterToggled>(_onArchivedFilterToggled);
    on<NoteCreateRequested>(_onCreateRequested);
    on<NoteUpdateRequested>(_onUpdateRequested);
    on<NoteChecklistItemToggled>(_onChecklistItemToggled);
    on<NoteSoftDeleteRequested>(_onSoftDeleteRequested);
    on<NoteMoveToWorkspaceRequested>(_onMoveToWorkspaceRequested);
    on<NotesFeedbackCleared>(_onFeedbackCleared);
  }

  final NotesRepository _repository;
  StreamSubscription<List<NoteEntity>>? _notesSub;

  Future<void> _onWorkspaceSubscribed(
    NotesWorkspaceSubscribed event,
    Emitter<NotesState> emit,
  ) async {
    if (state.workspaceId == event.workspaceId && _notesSub != null) {
      return;
    }
    await _notesSub?.cancel();
    emit(
      state.copyWith(
        status: NotesStatus.loading,
        workspaceId: event.workspaceId,
        clearSelectedTag: true,
        clearError: true,
      ),
    );
    _notesSub = _repository.watchNotes(event.workspaceId).listen(
          (notes) => add(NotesStreamUpdated(notes)),
          onError: (Object error) =>
              add(const NotesFeedbackCleared()),
        );
  }

  Future<void> _onCleared(
    NotesCleared event,
    Emitter<NotesState> emit,
  ) async {
    await _notesSub?.cancel();
    _notesSub = null;
    emit(const NotesState());
  }

  void _onStreamUpdated(
    NotesStreamUpdated event,
    Emitter<NotesState> emit,
  ) {
    emit(
      state.copyWith(
        status: NotesStatus.loaded,
        notes: event.notes,
      ),
    );
  }

  void _onSearchChanged(
    NotesSearchChanged event,
    Emitter<NotesState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onTagFilterChanged(
    NotesTagFilterChanged event,
    Emitter<NotesState> emit,
  ) {
    emit(
      state.copyWith(
        selectedTag: event.tag,
        clearSelectedTag: event.tag == null,
      ),
    );
  }

  void _onArchivedFilterToggled(
    NotesArchivedFilterToggled event,
    Emitter<NotesState> emit,
  ) {
    emit(
      state.copyWith(
        showArchived: event.showArchived,
        clearSelectedTag: true,
      ),
    );
  }

  Future<void> _onCreateRequested(
    NoteCreateRequested event,
    Emitter<NotesState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true, clearInfo: true));
    try {
      await _repository.createNote(
        workspaceId: event.workspaceId,
        actorUid: event.actorUid,
        title: event.title,
        content: event.content,
        isChecklist: event.isChecklist,
        checklistItems: event.checklistItems,
        colorIndex: event.colorIndex,
        tags: event.tags,
        isPinned: event.isPinned,
        reminderAt: event.reminderAt,
      );
      emit(state.copyWith(isSubmitting: false));
    } on Failure catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: '$e'));
    }
  }

  Future<void> _onUpdateRequested(
    NoteUpdateRequested event,
    Emitter<NotesState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true, clearInfo: true));
    try {
      await _repository.updateNote(
        note: event.note,
        actorUid: event.actorUid,
      );
      emit(state.copyWith(isSubmitting: false));
    } on Failure catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: '$e'));
    }
  }

  Future<void> _onChecklistItemToggled(
    NoteChecklistItemToggled event,
    Emitter<NotesState> emit,
  ) async {
    final updatedItems = event.note.checklistItems
        .map(
          (item) => item.id == event.itemId
              ? item.copyWith(isDone: !item.isDone)
              : item,
        )
        .toList(growable: false);
    final updatedNote = event.note.copyWith(checklistItems: updatedItems);
    try {
      await _repository.updateNote(note: updatedNote, actorUid: event.actorUid);
    } catch (e) {
      emit(state.copyWith(errorMessage: '$e'));
    }
  }

  Future<void> _onSoftDeleteRequested(
    NoteSoftDeleteRequested event,
    Emitter<NotesState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true, clearInfo: true));
    try {
      await _repository.softDeleteNote(
        note: event.note,
        actorUid: event.actorUid,
      );
      emit(state.copyWith(isSubmitting: false));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: '$e'));
    }
  }

  Future<void> _onMoveToWorkspaceRequested(
    NoteMoveToWorkspaceRequested event,
    Emitter<NotesState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true, clearInfo: true));
    try {
      await _repository.moveNoteToWorkspace(
        note: event.note,
        targetWorkspaceId: event.targetWorkspaceId,
        actorUid: event.actorUid,
      );
      emit(
        state.copyWith(
          isSubmitting: false,
          infoMessage: 'note_moved',
        ),
      );
    } on Failure catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: '$e'));
    }
  }

  void _onFeedbackCleared(
    NotesFeedbackCleared event,
    Emitter<NotesState> emit,
  ) {
    emit(state.copyWith(clearError: true, clearInfo: true));
  }

  @override
  Future<void> close() async {
    await _notesSub?.cancel();
    return super.close();
  }
}
