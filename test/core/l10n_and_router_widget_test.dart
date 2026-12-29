import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/features/attention_center/domain/entities/audit_entry_entity.dart';
import 'package:rideapp/features/attention_center/domain/entities/notification_item_entity.dart';
import 'package:rideapp/features/attention_center/domain/repositories/attention_center_repository.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/auth/domain/entities/user_profile_entity.dart';
import 'package:rideapp/features/auth/domain/repositories/auth_repository.dart';
import 'package:rideapp/features/budgets/domain/entities/budget_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/expense_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/settlement_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/workspace_category_entity.dart';
import 'package:rideapp/features/budgets/domain/repositories/budgets_repository.dart';
import 'package:rideapp/features/notes/domain/entities/note_entity.dart';
import 'package:rideapp/features/notes/domain/repositories/notes_repository.dart';
import 'package:rideapp/features/notes/domain/repositories/voice_input_service.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';
import 'package:rideapp/features/scores/domain/repositories/scores_repository.dart';
import 'package:rideapp/features/workspaces/domain/entities/public_profile_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_invite_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_member_entity.dart';
import 'package:rideapp/features/workspaces/domain/repositories/social_repository.dart';
import 'package:rideapp/features/workspaces/domain/repositories/workspaces_repository.dart';
import 'package:rideapp/main.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockWorkspacesRepository extends Mock implements WorkspacesRepository {}

class MockSocialRepository extends Mock implements SocialRepository {}

class MockNotesRepository extends Mock implements NotesRepository {}

class MockBudgetsRepository extends Mock implements BudgetsRepository {}

class MockScoresRepository extends Mock implements ScoresRepository {}

class MockAttentionCenterRepository extends Mock
    implements AttentionCenterRepository {}

class MockVoiceInputService extends Mock implements VoiceInputService {}

void main() {
  late MockAuthRepository authRepo;
  late MockWorkspacesRepository workspacesRepo;
  late MockSocialRepository socialRepo;
  late MockNotesRepository notesRepo;
  late MockBudgetsRepository budgetsRepo;
  late MockScoresRepository scoresRepo;
  late MockAttentionCenterRepository attentionRepo;
  late MockVoiceInputService voiceService;
  late StreamController<AuthSession?> authController;
  late StreamController<UserProfileEntity?> profileController;

  const session = AuthSession(
    uid: 'uid-widget',
    email: 'rider.demo@rideapp.test',
    displayName: 'Manuel Rider',
  );

  const profile = UserProfileEntity(
    uid: 'uid-widget',
    email: 'rider.demo@rideapp.test',
    displayName: 'Manuel Rider',
    preferences: UserPreferences(
      locale: 'en',
      baseCurrency: 'USD',
      gpsPrivacyDefault: GpsPrivacy.cityOnly,
    ),
  );

  const personalWs = WorkspaceEntity(
    id: 'ws-personal',
    name: 'Personal',
    type: WorkspaceType.personal,
    ownerId: 'uid-widget',
    memberIds: <String>['uid-widget'],
    baseCurrency: 'USD',
    createdBy: 'uid-widget',
    updatedBy: 'uid-widget',
  );

  setUpAll(() {
    registerFallbackValue(session);
    registerFallbackValue(profile);
    registerFallbackValue(const UserPreferences());
  });

  setUp(() {
    authRepo = MockAuthRepository();
    workspacesRepo = MockWorkspacesRepository();
    socialRepo = MockSocialRepository();
    notesRepo = MockNotesRepository();
    budgetsRepo = MockBudgetsRepository();
    scoresRepo = MockScoresRepository();
    attentionRepo = MockAttentionCenterRepository();
    voiceService = MockVoiceInputService();
    authController = StreamController<AuthSession?>.broadcast();
    profileController = StreamController<UserProfileEntity?>.broadcast();

    when(() => authRepo.authStateChanges)
        .thenAnswer((_) => authController.stream);
    when(() => authRepo.watchUserProfile('uid-widget'))
        .thenAnswer((_) => profileController.stream);
    when(
      () => authRepo.ensureUserProfile(
        any(),
        fallbackDisplayName: any(named: 'fallbackDisplayName'),
        initialPreferences: any(named: 'initialPreferences'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => authRepo.updateUserPreferences(
        currentProfile: any(named: 'currentProfile'),
        preferences: any(named: 'preferences'),
      ),
    ).thenAnswer((_) async {});

    when(
      () => workspacesRepo.ensureDefaultPersonalWorkspace(
        uid: any(named: 'uid'),
        displayName: any(named: 'displayName'),
        baseCurrency: any(named: 'baseCurrency'),
      ),
    ).thenAnswer((_) async => personalWs);
    when(() => workspacesRepo.watchWorkspaces(any()))
        .thenAnswer((_) => Stream<List<WorkspaceEntity>>.value([personalWs]));
    when(() => workspacesRepo.watchMembers(any()))
        .thenAnswer((_) => Stream<List<WorkspaceMemberEntity>>.value(const []));
    when(() => workspacesRepo.watchInvites(any()))
        .thenAnswer((_) => Stream<List<WorkspaceInviteEntity>>.value(const []));

    when(
      () => socialRepo.syncPublicProfile(
        uid: any(named: 'uid'),
        displayName: any(named: 'displayName'),
        photoUrl: any(named: 'photoUrl'),
      ),
    ).thenAnswer((_) async {});
    when(() => socialRepo.watchPublicProfiles())
        .thenAnswer((_) => Stream<List<PublicProfileEntity>>.value(const []));
    when(() => socialRepo.watchFollowingIds(any()))
        .thenAnswer((_) => Stream<Set<String>>.value(const <String>{}));
    when(() => socialRepo.watchFollowerIds(any()))
        .thenAnswer((_) => Stream<Set<String>>.value(const <String>{}));

    when(() => notesRepo.watchNotes(any()))
        .thenAnswer((_) => Stream<List<NoteEntity>>.value(const []));
    when(() => budgetsRepo.watchCategories(any())).thenAnswer(
      (_) => Stream<List<WorkspaceCategoryEntity>>.value(const []),
    );
    when(() => budgetsRepo.watchBudgets(any()))
        .thenAnswer((_) => Stream<List<BudgetEntity>>.value(const []));
    when(() => budgetsRepo.watchExpenses(any()))
        .thenAnswer((_) => Stream<List<ExpenseEntity>>.value(const []));
    when(() => budgetsRepo.watchSettlements(any()))
        .thenAnswer((_) => Stream<List<SettlementEntity>>.value(const []));
    when(() => scoresRepo.watchWorkspaceScores(any()))
        .thenAnswer((_) => Stream<List<ScoreEntity>>.value(const []));
    when(() => scoresRepo.watchPublicScores())
        .thenAnswer((_) => Stream<List<ScoreEntity>>.value(const []));
    when(() => scoresRepo.watchWorkspaceScoreCategories(any())).thenAnswer(
      (_) => Stream<List<ScoreCategoryEntity>>.value(const []),
    );
    when(() => attentionRepo.watchNotifications(any()))
        .thenAnswer((_) => Stream<List<NotificationItemEntity>>.value(const []));
    when(() => attentionRepo.watchServerAuditLogs(any()))
        .thenAnswer((_) => Stream<List<AuditEntryEntity>>.value(const []));
    when(() => attentionRepo.loadEmbeddedAuditEntries(any()))
        .thenAnswer((_) async => const <AuditEntryEntity>[]);
    when(() => voiceService.isListening).thenReturn(false);
    when(() => voiceService.stopAndPurge()).thenAnswer((_) async {});
  });

  tearDown(() async {
    await authController.close();
    await profileController.close();
  });

  Widget buildApp() {
    return RideApp(
      authRepository: authRepo,
      workspacesRepository: workspacesRepo,
      socialRepository: socialRepo,
      notesRepository: notesRepo,
      budgetsRepository: budgetsRepo,
      scoresRepository: scoresRepo,
      attentionCenterRepository: attentionRepo,
      voiceInputService: voiceService,
    );
  }

  testWidgets('redirects unauthenticated user to /auth and toggles EN -> ES',
      (tester) async {
    await tester.pumpWidget(buildApp());
    authController.add(null);
    await tester.pumpAndSettle();

    expect(find.text('Sign In'), findsWidgets);
    expect(find.text('Create Account'), findsOneWidget);

    await tester.tap(find.text('ES'));
    await tester.pumpAndSettle();

    expect(find.text('Iniciar Sesión'), findsWidgets);
    expect(find.text('Crear Cuenta'), findsOneWidget);
  });

  testWidgets(
      'routes authenticated user to Workspaces shell and switches Profile language to Spanish',
      (tester) async {
    await tester.pumpWidget(buildApp());
    authController.add(session);
    await tester.pump();
    profileController.add(profile);
    await tester.pumpAndSettle();

    expect(find.text('Workspaces'), findsWidgets);
    expect(find.text('Personal'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_profile')));
    await tester.pumpAndSettle();

    expect(find.text('Manuel Rider'), findsOneWidget);
    expect(find.text('Synced with Cloud Firestore'), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile_tab_preferences')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();

    expect(find.text('Preferencias'), findsOneWidget);
    expect(find.text('Idioma'), findsOneWidget);
    verify(
      () => authRepo.updateUserPreferences(
        currentProfile: profile,
        preferences: const UserPreferences(
          locale: 'es',
          baseCurrency: 'USD',
          gpsPrivacyDefault: GpsPrivacy.cityOnly,
        ),
      ),
    ).called(1);
  });
}
