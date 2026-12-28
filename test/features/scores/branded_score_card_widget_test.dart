import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';
import 'package:rideapp/features/scores/domain/repositories/scores_repository.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_bloc.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_event.dart';
import 'package:rideapp/features/scores/presentation/screens/public_score_share_screen.dart';
import 'package:rideapp/features/scores/presentation/widgets/branded_score_card_widget.dart';

class MockScoresRepository extends Mock implements ScoresRepository {}

void main() {
  final sampleScore = ScoreEntity(
    id: 'sc-card-1',
    workspaceId: 'ws-andes',
    title: 'Cerro San Cristóbal Summit',
    overallScore: 9.3,
    ratings: const {
      'route_quality': 9.5,
      'scenery': 9.0,
      'safety': 9.0,
    },
    weights: const {
      'route_quality': 2.0,
      'scenery': 1.5,
      'safety': 1.5,
    },
    review: 'Smooth morning climb with panoramic Andes views.',
    visibility: ScoreVisibility.public,
    location: SpatialMetadata(
      lat: -33.42,
      lng: -70.63,
      timestampUtc: DateTime.utc(2026, 12, 28, 13, 0),
      addressText: 'Santiago, RM, Chile',
      privacy: GpsPrivacy.cityOnly,
    ),
    authorDisplayName: 'Manuel Rider',
    createdBy: 'u1',
    updatedBy: 'u1',
  );

  testWidgets('BrandedScoreCardWidget renders overall score, rubric breakdown, and location',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: BrandedScoreCardWidget(score: sampleScore),
          ),
        ),
      ),
    );

    expect(find.text('Cerro San Cristóbal Summit'), findsOneWidget);
    expect(find.text('9.3'), findsOneWidget);
    expect(find.text('By Manuel Rider'), findsOneWidget);
    expect(find.text('Santiago, RM, Chile'), findsOneWidget);
    expect(find.text('Route Quality (2.0x)'), findsOneWidget);
    expect(find.text('rideapp'), findsOneWidget);
  });

  testWidgets('PublicScoreShareScreen resolves /s/:scoreId and displays share actions',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repo = MockScoresRepository();
    when(() => repo.watchWorkspaceScores(any()))
        .thenAnswer((_) => Stream<List<ScoreEntity>>.value([sampleScore]));
    when(() => repo.watchPublicScores())
        .thenAnswer((_) => Stream<List<ScoreEntity>>.value([sampleScore]));
    when(
      () => repo.getPublicScoreById(
        'sc-card-1',
        fallbackWorkspaceId: any(named: 'fallbackWorkspaceId'),
      ),
    ).thenAnswer((_) async => sampleScore);

    await tester.pumpWidget(
      RepositoryProvider<ScoresRepository>.value(
        value: repo,
        child: BlocProvider<ScoresBloc>(
          create: (_) => ScoresBloc(scoresRepository: repo)
            ..add(const ScoresWorkspaceSubscribed('ws-andes')),
          child: const MaterialApp(
            locale: Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: PublicScoreShareScreen(scoreId: 'sc-card-1'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Public Score Card'), findsOneWidget);
    expect(find.text('Cerro San Cristóbal Summit'), findsOneWidget);
    expect(find.text('https://rideapp-mmoscoso.web.app/s/sc-card-1'), findsWidgets);
    expect(find.text('Share PNG Card'), findsOneWidget);
    expect(find.text('Copy Markdown'), findsOneWidget);
  });
}
