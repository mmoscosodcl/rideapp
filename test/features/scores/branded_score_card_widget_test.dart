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

Widget _localizedApp(Widget home) {
  return MaterialApp(
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: home,
  );
}

void main() {
  final sampleScore = ScoreEntity(
    id: 'sc-card-1',
    workspaceId: 'ws-andes',
    title: 'Cerro San Cristóbal Summit',
    categoryId: 'place',
    categoryLabel: 'Place',
    categoryIcon: 'place',
    scoringMode: ScoringMode.rubric,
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

  const likertDrinkScore = ScoreEntity(
    id: 'sc-card-likert',
    workspaceId: 'ws-andes',
    title: 'Ethiopian Pour-Over',
    categoryId: 'drink',
    categoryLabel: 'Drink',
    categoryIcon: 'local_bar',
    scoringMode: ScoringMode.likert,
    likertValue: 5,
    overallScore: 10.0,
    ratings: {'likert': 10.0},
    weights: {'likert': 1.0},
    review: 'Floral aroma and clean citrus finish.',
    visibility: ScoreVisibility.public,
    authorDisplayName: 'Manuel Rider',
    createdBy: 'u1',
    updatedBy: 'u1',
  );

  const binaryCustomScore = ScoreEntity(
    id: 'sc-card-binary',
    workspaceId: 'ws-andes',
    title: 'Acquired Podcast',
    categoryId: 'custom-pod-1',
    categoryLabel: 'Podcast',
    categoryIcon: 'podcasts',
    scoringMode: ScoringMode.binary,
    isLiked: true,
    overallScore: 10.0,
    ratings: {'reaction': 10.0},
    weights: {'reaction': 1.0},
    review: 'Deep-dive company history episodes.',
    visibility: ScoreVisibility.public,
    authorDisplayName: 'Manuel Rider',
    createdBy: 'u1',
    updatedBy: 'u1',
  );

  testWidgets(
      'BrandedScoreCardWidget renders rubric, likert, and custom-category like/dislike modes',
      (tester) async {
    await tester.pumpWidget(
      _localizedApp(
        Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                BrandedScoreCardWidget(score: sampleScore),
                const SizedBox(height: 12),
                BrandedScoreCardWidget(score: likertDrinkScore),
                const SizedBox(height: 12),
                BrandedScoreCardWidget(score: binaryCustomScore),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Rubric card
    expect(find.text('Cerro San Cristóbal Summit'), findsOneWidget);
    expect(find.text('9.3'), findsOneWidget);
    expect(find.text('Route Quality (2.0x)'), findsOneWidget);

    // Likert card
    expect(find.text('Ethiopian Pour-Over'), findsOneWidget);
    expect(find.text('5 / 5 • Excellent'), findsOneWidget);
    expect(find.text('★★★★★'), findsOneWidget);

    // Binary Like/Dislike card with custom category
    expect(find.text('Acquired Podcast'), findsOneWidget);
    expect(find.text('LIKED'), findsOneWidget);
    expect(find.text('rideapp • PODCAST'), findsOneWidget);
  });

  testWidgets(
      'PublicScoreShareScreen resolves /s/:scoreId and displays share actions',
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
    when(() => repo.watchWorkspaceScoreCategories(any())).thenAnswer(
      (_) => Stream<List<ScoreCategoryEntity>>.value(const []),
    );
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
          child: _localizedApp(
            const PublicScoreShareScreen(scoreId: 'sc-card-1'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Public Score Card'), findsOneWidget);
    expect(find.text('Cerro San Cristóbal Summit'), findsOneWidget);
    expect(
      find.text('https://rideapp-mmoscoso.web.app/s/sc-card-1'),
      findsWidgets,
    );
    expect(find.text('Share PNG Card'), findsOneWidget);
    expect(find.text('Copy Markdown'), findsOneWidget);
  });
}
