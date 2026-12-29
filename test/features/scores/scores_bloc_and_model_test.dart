import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/scores/data/models/score_category_model.dart';
import 'package:rideapp/features/scores/data/models/score_model.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';
import 'package:rideapp/features/scores/domain/repositories/scores_repository.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_bloc.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_event.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_state.dart';

class MockScoresRepository extends Mock implements ScoresRepository {}

void main() {
  group('ScoreModel & ScoreCategoryModel serialization', () {
    test('toCreateFirestore matches Blueprint Section 3 / Sprint 8 firestore.rules keys', () {
      final model = ScoreModel(
        id: 'sc-1',
        workspaceId: 'ws-andes',
        title: 'Farellones Hairpins',
        categoryId: ScoreCategoryEntity.placeId,
        categoryLabel: 'Place',
        categoryIcon: 'place',
        scoringMode: ScoringMode.rubric,
        overallScore: 9.4,
        ratings: const {'route_quality': 9.5, 'scenery': 9.5},
        weights: const {'route_quality': 2.0, 'scenery': 1.5},
        review: '40 switchbacks of pure joy.',
        visibility: ScoreVisibility.public,
        photoCleanUrl: '/local/clean.jpg',
        photoWatermarkedUrl: '/local/wm.png',
        location: SpatialMetadata(
          lat: -33.35,
          lng: -70.31,
          timestampUtc: DateTime.utc(2026, 12, 28, 13, 0),
          geohash: '66j9',
          addressText: 'Santiago, RM, Chile',
          privacy: GpsPrivacy.cityOnly,
        ),
        authorDisplayName: 'Manuel Rider',
        createdBy: 'u1',
        updatedBy: 'u1',
      );

      final map = model.toCreateFirestore();
      expect(map['id'], 'sc-1');
      expect(map['workspaceId'], 'ws-andes');
      expect(map['categoryId'], 'place');
      expect(map['categoryLabel'], 'Place');
      expect(map['scoringMode'], 'rubric');
      expect(map['likertValue'], isNull);
      expect(map['isLiked'], isNull);
      expect(map['overallScore'], 9.4);
      expect(map['visibility'], 'public');
      expect(map['version'], 1);
      expect(map['isDeleted'], false);
      expect((map['location'] as Map)['privacy'], 'cityOnly');
    });

    test('decodes legacy Sprint 6 docs cleanly as Place + Rubric', () {
      final decoded = ScoreModel.fromMap(
        const {
          'id': 'legacy-1',
          'workspaceId': 'ws-andes',
          'title': 'Cajon del Maipo Climb',
          'overallScore': 9.4,
          'ratings': {'route_quality': 9.5},
          'visibility': 'public',
          'createdBy': 'u1',
          'updatedBy': 'u1',
        },
        id: 'legacy-1',
        workspaceId: 'ws-andes',
      );

      expect(decoded.categoryId, 'place');
      expect(decoded.categoryLabel, 'Place');
      expect(decoded.categoryIcon, 'place');
      expect(decoded.scoringMode, ScoringMode.rubric);
      expect(decoded.likertValue, isNull);
      expect(decoded.isLiked, isNull);
    });

    test('serializes Likert, Binary Like/Dislike, and custom ScoreCategoryModel', () {
      const likertModel = ScoreModel(
        id: 'sc-likert',
        workspaceId: 'ws-andes',
        title: 'Flat White',
        categoryId: 'drink',
        categoryLabel: 'Drink',
        categoryIcon: 'local_bar',
        scoringMode: ScoringMode.likert,
        likertValue: 5,
        overallScore: 10.0,
        ratings: {'likert': 10.0},
        weights: {'likert': 1.0},
        visibility: ScoreVisibility.public,
        createdBy: 'u1',
        updatedBy: 'u1',
      );
      final likertMap = likertModel.toCreateFirestore();
      expect(likertMap['scoringMode'], 'likert');
      expect(likertMap['likertValue'], 5);
      expect(likertMap['isLiked'], isNull);

      const binaryModel = ScoreModel(
        id: 'sc-bin',
        workspaceId: 'ws-andes',
        title: 'Darknet Diaries',
        categoryId: 'cat-pod',
        categoryLabel: 'Podcast',
        categoryIcon: 'podcasts',
        scoringMode: ScoringMode.binary,
        isLiked: true,
        overallScore: 10.0,
        ratings: {'reaction': 10.0},
        weights: {'reaction': 1.0},
        visibility: ScoreVisibility.group,
        createdBy: 'u1',
        updatedBy: 'u1',
      );
      final binMap = binaryModel.toCreateFirestore();
      expect(binMap['scoringMode'], 'binary');
      expect(binMap['isLiked'], true);
      expect(binMap['categoryLabel'], 'Podcast');

      const catModel = ScoreCategoryModel(
        id: 'cat-pod',
        workspaceId: 'ws-andes',
        name: 'Podcast',
        icon: 'podcasts',
        colorHex: '#9333EA',
        defaultScoringMode: ScoringMode.binary,
      );
      final catMap = catModel.toCreateFirestore(actorUid: 'u1');
      expect(catMap['type'], 'score');
      expect(catMap['defaultScoringMode'], 'binary');
      expect(catMap['name'], 'Podcast');
    });
  });

  group('ScoresBloc', () {
    late MockScoresRepository repo;
    late StreamController<List<ScoreEntity>> wsCtrl;
    late StreamController<List<ScoreEntity>> pubCtrl;
    late StreamController<List<ScoreCategoryEntity>> catCtrl;

    const publicScore = ScoreEntity(
      id: 'sc-pub',
      workspaceId: 'ws-andes',
      title: 'Andes Summit',
      categoryId: 'place',
      categoryLabel: 'Place',
      scoringMode: ScoringMode.rubric,
      overallScore: 9.5,
      ratings: {'route_quality': 9.5},
      visibility: ScoreVisibility.public,
      createdBy: 'u1',
      updatedBy: 'u1',
    );

    const drinkLikertScore = ScoreEntity(
      id: 'sc-drink',
      workspaceId: 'ws-andes',
      title: 'Oat Cortado',
      categoryId: 'drink',
      categoryLabel: 'Drink',
      categoryIcon: 'local_bar',
      scoringMode: ScoringMode.likert,
      likertValue: 5,
      overallScore: 10.0,
      ratings: {'likert': 10.0},
      visibility: ScoreVisibility.public,
      createdBy: 'u1',
      updatedBy: 'u1',
    );

    const privateScoreByOther = ScoreEntity(
      id: 'sc-priv-other',
      workspaceId: 'ws-andes',
      title: 'Private Note Score',
      overallScore: 7.0,
      ratings: {'route_quality': 7.0},
      visibility: ScoreVisibility.private,
      createdBy: 'u2',
      updatedBy: 'u2',
    );

    const customPodcastCategory = ScoreCategoryEntity(
      id: 'cat-podcast',
      workspaceId: 'ws-andes',
      name: 'Podcast',
      icon: 'podcasts',
      colorHex: '#9333EA',
      defaultScoringMode: ScoringMode.binary,
    );

    setUpAll(() {
      registerFallbackValue(ScoreVisibility.public);
      registerFallbackValue(ScoringMode.rubric);
    });

    setUp(() {
      repo = MockScoresRepository();
      wsCtrl = StreamController<List<ScoreEntity>>.broadcast();
      pubCtrl = StreamController<List<ScoreEntity>>.broadcast();
      catCtrl = StreamController<List<ScoreCategoryEntity>>.broadcast();

      when(() => repo.watchWorkspaceScores('ws-andes'))
          .thenAnswer((_) => wsCtrl.stream);
      when(() => repo.watchPublicScores()).thenAnswer((_) => pubCtrl.stream);
      when(() => repo.watchWorkspaceScoreCategories('ws-andes'))
          .thenAnswer((_) => catCtrl.stream);
      when(
        () => repo.createScoreCategory(
          workspaceId: any(named: 'workspaceId'),
          name: any(named: 'name'),
          icon: any(named: 'icon'),
          colorHex: any(named: 'colorHex'),
          defaultScoringMode: any(named: 'defaultScoringMode'),
          actorUid: any(named: 'actorUid'),
        ),
      ).thenAnswer((_) async => customPodcastCategory);
      when(
        () => repo.createScore(
          workspaceId: any(named: 'workspaceId'),
          title: any(named: 'title'),
          categoryId: any(named: 'categoryId'),
          categoryLabel: any(named: 'categoryLabel'),
          categoryIcon: any(named: 'categoryIcon'),
          scoringMode: any(named: 'scoringMode'),
          likertValue: any(named: 'likertValue'),
          isLiked: any(named: 'isLiked'),
          overallScore: any(named: 'overallScore'),
          ratings: any(named: 'ratings'),
          weights: any(named: 'weights'),
          review: any(named: 'review'),
          visibility: any(named: 'visibility'),
          photoCleanUrl: any(named: 'photoCleanUrl'),
          photoWatermarkedUrl: any(named: 'photoWatermarkedUrl'),
          location: any(named: 'location'),
          authorDisplayName: any(named: 'authorDisplayName'),
          actorUid: any(named: 'actorUid'),
        ),
      ).thenAnswer((_) async => publicScore);
    });

    tearDown(() async {
      await wsCtrl.close();
      await pubCtrl.close();
      await catCtrl.close();
    });

    blocTest<ScoresBloc, ScoresState>(
      'filters private scores by author and filters workspace/public scores by category',
      build: () => ScoresBloc(scoresRepository: repo),
      act: (bloc) async {
        bloc.add(const ScoresWorkspaceSubscribed('ws-andes'));
        await Future<void>.delayed(Duration.zero);
        wsCtrl.add([publicScore, drinkLikertScore, privateScoreByOther]);
        pubCtrl.add(const []);
        bloc.add(const ScoresCategoryFilterChanged('drink'));
      },
      verify: (bloc) {
        expect(bloc.state.visibleWorkspaceScores('u1').single.id, 'sc-drink');
        expect(bloc.state.effectivePublicScores.single.id, 'sc-drink');
      },
    );

    blocTest<ScoresBloc, ScoresState>(
      'creates a custom user score category and merges it into allCategories',
      build: () => ScoresBloc(scoresRepository: repo),
      act: (bloc) async {
        bloc.add(const ScoresWorkspaceSubscribed('ws-andes'));
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const ScoreCategoryCreateRequested(
            name: 'Podcast',
            icon: 'podcasts',
            colorHex: '#9333EA',
            defaultScoringMode: ScoringMode.binary,
            actorUid: 'u1',
          ),
        );
      },
      verify: (bloc) {
        expect(bloc.state.successMessage, 'category_saved');
        expect(bloc.state.lastCreatedCategory?.name, 'Podcast');
        expect(
          bloc.state.allCategories.any((c) => c.id == 'cat-podcast'),
          isTrue,
        );
      },
    );

    blocTest<ScoresBloc, ScoresState>(
      'creates a new score and emits score_saved feedback',
      build: () => ScoresBloc(scoresRepository: repo),
      act: (bloc) async {
        bloc.add(const ScoresWorkspaceSubscribed('ws-andes'));
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const ScoreCreateRequested(
            title: 'Andes Summit',
            categoryId: 'place',
            categoryLabel: 'Place',
            categoryIcon: 'place',
            scoringMode: ScoringMode.rubric,
            overallScore: 9.5,
            ratings: {'route_quality': 9.5},
            weights: {'route_quality': 2.0},
            visibility: ScoreVisibility.public,
            authorDisplayName: 'Manuel Rider',
            actorUid: 'u1',
          ),
        );
      },
      verify: (bloc) {
        expect(bloc.state.successMessage, 'score_saved');
        verify(
          () => repo.createScore(
            workspaceId: 'ws-andes',
            title: 'Andes Summit',
            categoryId: 'place',
            categoryLabel: 'Place',
            categoryIcon: 'place',
            scoringMode: ScoringMode.rubric,
            likertValue: null,
            isLiked: null,
            overallScore: 9.5,
            ratings: const {'route_quality': 9.5},
            weights: const {'route_quality': 2.0},
            review: null,
            visibility: ScoreVisibility.public,
            photoCleanUrl: null,
            photoWatermarkedUrl: null,
            location: null,
            authorDisplayName: 'Manuel Rider',
            actorUid: 'u1',
          ),
        ).called(1);
      },
    );
  });
}
