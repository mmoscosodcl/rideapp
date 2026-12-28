import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/features/notes/data/models/note_model.dart';
import 'package:rideapp/features/notes/domain/entities/checklist_item.dart';
import 'package:rideapp/features/notes/domain/entities/note_entity.dart';
import 'package:rideapp/features/notes/domain/repositories/notes_repository.dart';
import 'package:rideapp/features/notes/presentation/bloc/notes_bloc.dart';
import 'package:rideapp/features/notes/presentation/bloc/notes_event.dart';
import 'package:rideapp/features/notes/presentation/bloc/notes_state.dart';

class MockNotesRepository extends Mock implements NotesRepository {}

void main() {
  group('NoteModel serialization', () {
    test('toCreateFirestore produces valid Blueprint schema with version=1',
        () {
      const model = NoteModel(
        id: 'note-1',
        workspaceId: 'ws-1',
        title: 'Packing List',
        isChecklist: true,
        checklistItems: [
          ChecklistItem(id: 'i1', text: 'Helmet', isDone: true),
          ChecklistItem(id: 'i2', text: 'Tire pump', isDone: false),
        ],
        colorIndex: 2,
        tags: ['trip', 'gear'],
        isPinned: true,
        createdBy: 'uid-1',
        updatedBy: 'uid-1',
      );

      final map = model.toCreateFirestore();
      expect(map['id'], 'note-1');
      expect(map['workspaceId'], 'ws-1');
      expect(map['isChecklist'], isTrue);
      expect((map['checklistItems'] as List).length, 2);
      expect(map['colorIndex'], 2);
      expect(map['tags'], ['trip', 'gear']);
      expect(map['isPinned'], isTrue);
      expect(map['isArchived'], isFalse);
      expect(map['isDeleted'], isFalse);
      expect(map['version'], 1);
      expect(map['createdAt'], isA<FieldValue>());
      expect(map['updatedAt'], isA<FieldValue>());
    });

    test('toSoftDeleteFirestore increments version and sets soft-delete fields',
        () {
      const note = NoteEntity(
        id: 'note-1',
        workspaceId: 'ws-1',
        title: 'Old note',
        createdBy: 'uid-1',
        updatedBy: 'uid-1',
        version: 4,
      );

      final map = NoteModel.toSoftDeleteFirestore(
        note: note,
        actorUid: 'uid-1',
      );
      expect(map['isDeleted'], isTrue);
      expect(map['deletedBy'], 'uid-1');
      expect(map['deletedAt'], isA<FieldValue>());
      expect(map['version'], 5);
    });
  });

  group('NotesBloc', () {
    late MockNotesRepository repository;
    late StreamController<List<NoteEntity>> notesController;

    const notePinned = NoteEntity(
      id: 'n-1',
      workspaceId: 'ws-1',
      title: 'Andes Packing',
      isChecklist: true,
      checklistItems: [
        ChecklistItem(id: 'c1', text: 'Check tire pressure', isDone: false),
      ],
      tags: ['gear'],
      isPinned: true,
      createdBy: 'uid-1',
      updatedBy: 'uid-1',
    );

    const noteArchived = NoteEntity(
      id: 'n-2',
      workspaceId: 'ws-1',
      title: 'Past Trip Notes',
      content: 'Great coffee stop in Curico',
      tags: ['coffee'],
      isArchived: true,
      createdBy: 'uid-1',
      updatedBy: 'uid-1',
    );

    setUpAll(() {
      registerFallbackValue(notePinned);
    });

    setUp(() {
      repository = MockNotesRepository();
      notesController = StreamController<List<NoteEntity>>.broadcast();
      when(() => repository.watchNotes('ws-1'))
          .thenAnswer((_) => notesController.stream);
    });

    tearDown(() async {
      await notesController.close();
    });

    blocTest<NotesBloc, NotesState>(
      'loads workspace notes and filters by search query, tag, and archive flag',
      build: () => NotesBloc(notesRepository: repository),
      act: (bloc) async {
        bloc.add(const NotesWorkspaceSubscribed('ws-1'));
        await Future<void>.delayed(Duration.zero);
        notesController.add([notePinned, noteArchived]);
        bloc.add(const NotesSearchChanged('tire'));
      },
      verify: (bloc) {
        expect(bloc.state.pinnedNotes, [notePinned]);
        expect(bloc.state.otherNotes, isEmpty);
        expect(bloc.state.availableTags, ['gear']);
      },
    );

    blocTest<NotesBloc, NotesState>(
      'toggles checklist item and calls updateNote',
      setUp: () {
        when(
          () => repository.updateNote(
            note: any(named: 'note'),
            actorUid: 'uid-1',
          ),
        ).thenAnswer((_) async {});
      },
      build: () => NotesBloc(notesRepository: repository),
      act: (bloc) => bloc.add(
        const NoteChecklistItemToggled(
          note: notePinned,
          itemId: 'c1',
          actorUid: 'uid-1',
        ),
      ),
      verify: (_) {
        final captured = verify(
          () => repository.updateNote(
            note: captureAny(named: 'note'),
            actorUid: 'uid-1',
          ),
        ).captured.single as NoteEntity;
        expect(captured.checklistItems.first.isDone, isTrue);
      },
    );

    blocTest<NotesBloc, NotesState>(
      'moves note across workspaces and emits note_moved feedback',
      setUp: () {
        when(
          () => repository.moveNoteToWorkspace(
            note: notePinned,
            targetWorkspaceId: 'ws-2',
            actorUid: 'uid-1',
          ),
        ).thenAnswer((_) async => notePinned.copyWith(workspaceId: 'ws-2'));
      },
      build: () => NotesBloc(notesRepository: repository),
      act: (bloc) => bloc.add(
        const NoteMoveToWorkspaceRequested(
          note: notePinned,
          targetWorkspaceId: 'ws-2',
          actorUid: 'uid-1',
        ),
      ),
      expect: () => [
        const NotesState(isSubmitting: true),
        const NotesState(isSubmitting: false, infoMessage: 'note_moved'),
      ],
    );
  });
}
