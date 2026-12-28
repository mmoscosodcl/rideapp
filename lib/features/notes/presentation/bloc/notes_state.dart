import 'package:equatable/equatable.dart';
import 'package:rideapp/features/notes/domain/entities/note_entity.dart';

enum NotesStatus { initial, loading, loaded, failure }

class NotesState extends Equatable {
  const NotesState({
    this.status = NotesStatus.initial,
    this.workspaceId,
    this.notes = const <NoteEntity>[],
    this.searchQuery = '',
    this.selectedTag,
    this.showArchived = false,
    this.isSubmitting = false,
    this.errorMessage,
    this.infoMessage,
  });

  final NotesStatus status;
  final String? workspaceId;
  final List<NoteEntity> notes;
  final String searchQuery;
  final String? selectedTag;
  final bool showArchived;
  final bool isSubmitting;
  final String? errorMessage;
  final String? infoMessage;

  /// All distinct tags present in the current archive view.
  List<String> get availableTags {
    final tagSet = <String>{};
    for (final note in notes) {
      if (note.isArchived == showArchived) {
        tagSet.addAll(note.tags);
      }
    }
    final sorted = tagSet.toList()..sort();
    return sorted;
  }

  List<NoteEntity> get filteredNotes {
    final query = searchQuery.trim().toLowerCase();
    return notes.where((note) {
      if (note.isArchived != showArchived) return false;
      if (selectedTag != null && !note.tags.contains(selectedTag)) return false;
      if (query.isEmpty) return true;
      final inTitle = note.title.toLowerCase().contains(query);
      final inContent = note.content.toLowerCase().contains(query);
      final inTags = note.tags.any((t) => t.toLowerCase().contains(query));
      final inChecklist = note.checklistItems
          .any((item) => item.text.toLowerCase().contains(query));
      return inTitle || inContent || inTags || inChecklist;
    }).toList(growable: false);
  }

  List<NoteEntity> get pinnedNotes =>
      filteredNotes.where((n) => n.isPinned).toList(growable: false);

  List<NoteEntity> get otherNotes =>
      filteredNotes.where((n) => !n.isPinned).toList(growable: false);

  NotesState copyWith({
    NotesStatus? status,
    String? workspaceId,
    bool clearWorkspaceId = false,
    List<NoteEntity>? notes,
    String? searchQuery,
    String? selectedTag,
    bool clearSelectedTag = false,
    bool? showArchived,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
  }) {
    return NotesState(
      status: status ?? this.status,
      workspaceId:
          clearWorkspaceId ? null : (workspaceId ?? this.workspaceId),
      notes: notes ?? this.notes,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedTag:
          clearSelectedTag ? null : (selectedTag ?? this.selectedTag),
      showArchived: showArchived ?? this.showArchived,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        workspaceId,
        notes,
        searchQuery,
        selectedTag,
        showArchived,
        isSubmitting,
        errorMessage,
        infoMessage,
      ];
}
