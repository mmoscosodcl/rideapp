import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/auth/domain/entities/user_profile_entity.dart';
import 'package:rideapp/features/auth/domain/repositories/auth_repository.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_event.dart';
import 'package:rideapp/features/auth/presentation/cubit/locale_cubit.dart';
import 'package:rideapp/features/notes/domain/entities/checklist_item.dart';
import 'package:rideapp/features/notes/domain/entities/note_entity.dart';
import 'package:rideapp/features/notes/domain/repositories/notes_repository.dart';
import 'package:rideapp/features/notes/domain/repositories/voice_input_service.dart';
import 'package:rideapp/features/notes/presentation/bloc/notes_bloc.dart';
import 'package:rideapp/features/notes/presentation/screens/note_editor_screen.dart';
import 'package:rideapp/features/workspaces/domain/repositories/workspaces_repository.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_bloc.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockNotesRepository extends Mock implements NotesRepository {}

class MockWorkspacesRepository extends Mock implements WorkspacesRepository {}

class FakeVoiceInputService implements VoiceInputService {
  bool listening = false;
  bool purged = false;
  String? lastLocale;

  @override
  bool get isListening => listening;

  @override
  Future<bool> initialize() async => true;

  @override
  Future<void> startListening({
    required String languageCode,
    required void Function(String recognizedWords, bool isFinal) onResult,
    void Function(String error)? onError,
  }) async {
    listening = true;
    lastLocale = languageCode;
    onResult('Bring rain jacket and spare tube', false);
  }

  @override
  Future<void> stopAndPurge() async {
    listening = false;
    purged = true;
  }
}

void main() {
  late MockAuthRepository authRepo;
  late MockNotesRepository notesRepo;
  late MockWorkspacesRepository workspacesRepo;
  late FakeVoiceInputService fakeVoice;

  setUpAll(() {
    registerFallbackValue(const AuthSession(uid: 'uid-1'));
    registerFallbackValue(const UserPreferences());
  });

  setUp(() {
    authRepo = MockAuthRepository();
    notesRepo = MockNotesRepository();
    workspacesRepo = MockWorkspacesRepository();
    fakeVoice = FakeVoiceInputService();

    when(() => authRepo.authStateChanges).thenAnswer(
      (_) => const Stream<AuthSession?>.empty(),
    );
    when(() => authRepo.watchUserProfile(any())).thenAnswer(
      (_) => const Stream<UserProfileEntity?>.empty(),
    );
    when(
      () => authRepo.ensureUserProfile(
        any(),
        fallbackDisplayName: any(named: 'fallbackDisplayName'),
        initialPreferences: any(named: 'initialPreferences'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => notesRepo.createNote(
        workspaceId: any(named: 'workspaceId'),
        actorUid: any(named: 'actorUid'),
        title: any(named: 'title'),
        content: any(named: 'content'),
        isChecklist: any(named: 'isChecklist'),
        checklistItems: any(named: 'checklistItems'),
        colorIndex: any(named: 'colorIndex'),
        tags: any(named: 'tags'),
        isPinned: any(named: 'isPinned'),
        reminderAt: any(named: 'reminderAt'),
      ),
    ).thenAnswer(
      (_) async => const NoteEntity(
        id: 'new-1',
        workspaceId: 'ws-1',
        title: 'Test',
        createdBy: 'uid-1',
        updatedBy: 'uid-1',
      ),
    );
  });

  testWidgets('NoteEditorScreen streams voice-to-text and purges audio on stop',
      (tester) async {
    final authBloc = AuthBloc(authRepository: authRepo)
      ..add(
        const AuthSessionChanged(
          AuthSession(uid: 'uid-1', email: 'rider@rideapp.test'),
        ),
      );
    final notesBloc = NotesBloc(notesRepository: notesRepo);
    final workspacesBloc = WorkspacesBloc(workspacesRepository: workspacesRepo);
    final localeCubit = LocaleCubit();

    await tester.pumpWidget(
      RepositoryProvider<VoiceInputService>.value(
        value: fakeVoice,
        child: MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>(create: (_) => authBloc),
            BlocProvider<NotesBloc>(create: (_) => notesBloc),
            BlocProvider<WorkspacesBloc>(create: (_) => workspacesBloc),
            BlocProvider<LocaleCubit>(create: (_) => localeCubit),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: NoteEditorScreen(workspaceId: 'ws-1', noteId: 'new'),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('note_voice_button')));
    await tester.pump();

    expect(find.byKey(const Key('voice_listening_banner')), findsOneWidget);
    expect(find.text('Listening... speak now'), findsOneWidget);
    expect(find.text('Bring rain jacket and spare tube'), findsOneWidget);
    expect(fakeVoice.lastLocale, 'en');

    await tester.tap(find.byKey(const Key('note_voice_button')));
    await tester.pump();

    expect(fakeVoice.purged, isTrue);
    expect(find.byKey(const Key('voice_listening_banner')), findsNothing);
  });

  testWidgets('NoteEditorScreen creates checklist note with items and tags',
      (tester) async {
    final authBloc = AuthBloc(authRepository: authRepo)
      ..add(
        const AuthSessionChanged(
          AuthSession(uid: 'uid-1', email: 'rider@rideapp.test'),
        ),
      );
    final notesBloc = NotesBloc(notesRepository: notesRepo);
    final workspacesBloc = WorkspacesBloc(workspacesRepository: workspacesRepo);
    final localeCubit = LocaleCubit();

    await tester.pumpWidget(
      RepositoryProvider<VoiceInputService>.value(
        value: fakeVoice,
        child: MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>(create: (_) => authBloc),
            BlocProvider<NotesBloc>(create: (_) => notesBloc),
            BlocProvider<WorkspacesBloc>(create: (_) => workspacesBloc),
            BlocProvider<LocaleCubit>(create: (_) => localeCubit),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: NoteEditorScreen(workspaceId: 'ws-1', noteId: 'new'),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Checklist'));
    await tester.pump();

    await tester.enterText(
      find.byKey(const Key('note_title_input')),
      'Pre-Ride Checklist',
    );
    await tester.enterText(
      find.byKey(const Key('checklist_new_item_input')),
      'Check tire pressure',
    );
    await tester.tap(find.byKey(const Key('checklist_add_item_button')));
    await tester.pump();

    await tester.enterText(find.byKey(const Key('note_tag_input')), 'safety');
    await tester.tap(find.byKey(const Key('note_tag_add_button')));
    await tester.pump();

    await tester.tap(find.byKey(const Key('note_save_button')));
    await tester.pump();

    final captured = verify(
      () => notesRepo.createNote(
        workspaceId: 'ws-1',
        actorUid: 'uid-1',
        title: 'Pre-Ride Checklist',
        content: '',
        isChecklist: true,
        checklistItems: captureAny(named: 'checklistItems'),
        colorIndex: 0,
        tags: ['safety'],
        isPinned: false,
        reminderAt: null,
      ),
    ).captured.single as List<ChecklistItem>;
    expect(captured.length, 1);
    expect(captured.first.text, 'Check tire pressure');
  });
}
