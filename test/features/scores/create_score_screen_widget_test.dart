import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/auth/domain/entities/user_profile_entity.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_state.dart';
import 'package:rideapp/features/media_gps/domain/entities/captured_media_asset.dart';
import 'package:rideapp/features/media_gps/domain/repositories/camera_repository.dart';
import 'package:rideapp/features/media_gps/domain/repositories/location_repository.dart';
import 'package:rideapp/features/media_gps/domain/repositories/media_storage_repository.dart';
import 'package:rideapp/features/media_gps/presentation/bloc/media_gps_bloc.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';
import 'package:rideapp/features/scores/domain/repositories/scores_repository.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_bloc.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_event.dart';
import 'package:rideapp/features/scores/presentation/screens/create_score_screen.dart';

class MockScoresRepository extends Mock implements ScoresRepository {}

class MockAuthBloc extends Mock implements AuthBloc {}

class MockLocationRepository extends Mock implements LocationRepository {}

class MockCameraRepository extends Mock implements CameraRepository {}

class MockMediaStorageRepository extends Mock
    implements MediaStorageRepository {}

void main() {
  late MockScoresRepository scoresRepo;
  late MockAuthBloc authBloc;
  late MediaGpsBloc mediaGpsBloc;

  const session = AuthSession(
    uid: 'u1',
    email: 'rider.demo@rideapp.test',
    displayName: 'Manuel Rider',
  );

  setUpAll(() {
    registerFallbackValue(ScoringMode.likert);
    registerFallbackValue(ScoreVisibility.public);
  });

  setUp(() {
    scoresRepo = MockScoresRepository();
    authBloc = MockAuthBloc();
    final locRepo = MockLocationRepository();
    final camRepo = MockCameraRepository();
    final storeRepo = MockMediaStorageRepository();

    when(() => storeRepo.listAssets())
        .thenAnswer((_) async => const <CapturedMediaAsset>[]);
    mediaGpsBloc = MediaGpsBloc(
      locationRepository: locRepo,
      cameraRepository: camRepo,
      storageRepository: storeRepo,
    );

    when(() => authBloc.state).thenReturn(
      const AuthState(
        status: AuthStatus.authenticated,
        session: session,
        profile: UserProfileEntity(
          uid: 'u1',
          email: 'rider.demo@rideapp.test',
          displayName: 'Manuel Rider',
        ),
      ),
    );
    when(() => authBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => scoresRepo.watchWorkspaceScores(any()))
        .thenAnswer((_) => Stream.value(const <ScoreEntity>[]));
    when(() => scoresRepo.watchPublicScores())
        .thenAnswer((_) => Stream.value(const <ScoreEntity>[]));
    when(() => scoresRepo.watchWorkspaceScoreCategories(any()))
        .thenAnswer((_) => Stream.value(const <ScoreCategoryEntity>[]));
    when(
      () => scoresRepo.createScoreCategory(
        workspaceId: any(named: 'workspaceId'),
        name: any(named: 'name'),
        icon: any(named: 'icon'),
        colorHex: any(named: 'colorHex'),
        defaultScoringMode: any(named: 'defaultScoringMode'),
        actorUid: any(named: 'actorUid'),
      ),
    ).thenAnswer(
      (_) async => const ScoreCategoryEntity(
        id: 'cat-custom-1',
        workspaceId: 'ws-andes',
        name: 'Podcast',
        icon: 'podcasts',
        colorHex: '#2563EB',
        defaultScoringMode: ScoringMode.binary,
      ),
    );
  });

  tearDown(() async {
    await mediaGpsBloc.close();
  });

  testWidgets(
      'CreateScoreScreen switches between Place Rubric, Drink Likert, Like/Dislike, and creates custom category',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final scoresBloc = ScoresBloc(scoresRepository: scoresRepo)
      ..add(const ScoresWorkspaceSubscribed('ws-andes'));
    addTearDown(scoresBloc.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<ScoresBloc>.value(value: scoresBloc),
          BlocProvider<MediaGpsBloc>.value(value: mediaGpsBloc),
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
          home: CreateScoreScreen(workspaceId: 'ws-andes'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Default Place starts in Multi-Point Rubric mode
    expect(find.text('Route Quality'), findsOneWidget);
    expect(find.text('Add Criterion'), findsOneWidget);

    // 2. Selecting Drink auto-switches to 5-Point Likert mode
    await tester.tap(find.text('Drink'));
    await tester.pumpAndSettle();
    expect(find.text('How would you rate it?'), findsOneWidget);
    expect(find.text('Excellent'), findsWidgets);
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('Poor'), findsOneWidget);

    // 3. Scroll back up and select Like / Dislike
    await tester.drag(find.byType(ListView), const Offset(0, 450));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Like / Dislike'));
    await tester.pumpAndSettle();
    expect(find.text('Your verdict'), findsWidgets);
    expect(find.text('Like'), findsOneWidget);
    expect(find.text('Dislike'), findsOneWidget);

    // 4. Tapping "+ New" opens Create Score Category dialog and persists custom category
    await tester.tap(find.text('New'));
    await tester.pumpAndSettle();
    expect(find.text('Create Score Category'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Category name (e.g. Podcast, Coffee Gear)',
      ),
      'Podcast',
    );
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();

    verify(
      () => scoresRepo.createScoreCategory(
        workspaceId: 'ws-andes',
        name: 'Podcast',
        icon: any(named: 'icon'),
        colorHex: any(named: 'colorHex'),
        defaultScoringMode: any(named: 'defaultScoringMode'),
        actorUid: 'u1',
      ),
    ).called(1);
    expect(find.text('Podcast'), findsOneWidget);
  });
}
