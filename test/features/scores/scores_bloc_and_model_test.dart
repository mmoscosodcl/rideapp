import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/features/auth/domain/entities/user_preferences.dart';
import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/scores/data/models/score_model.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';
import 'package:rideapp/features/scores/domain/repositories/scores_repository.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_bloc.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_event.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_state.dart';

class MockScoresRepository extends Mock implements ScoresRepository {}

void main() {
  group('ScoreModel serialization', () {
    test('toCreateFirestore matches Blueprint Section 3 / firestore.rules keys', () {
      final model = ScoreModel(
        id: 'sc-1',
        workspaceId: 'ws-andes',
        title: 'Farellones Hairpins',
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
      expect(map['overallScore'], 9.4);
      expect(map['visibility'], 'public');
      expect(map['version'], 1);
      expect(map['isDeleted'], false);
      expect((map['location'] as Map)['privacy'], 'cityOnly');
    });
  });

  group('ScoresBloc', () {
    late MockScoresRepository repo;
    late StreamController<List<ScoreEntity>> wsCtrl;
    late StreamController<List<ScoreEntity>> pubCtrl;

    const publicScore = ScoreEntity(
      id: 'sc-pub',
      workspaceId: 'ws-andes',
      title: 'Andes Summit',
      overallScore: 9.5,
      ratings: {'route_quality': 9.5},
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

    setUpAll(() {
      registerFallbackValue(ScoreVisibility.public);
    });

    setUp(() {
      repo = MockScoresRepository();
      wsCtrl = StreamController<List<ScoreEntity>>.broadcast();
      pubCtrl = StreamController<List<ScoreEntity>>.broadcast();

      when(() => repo.watchWorkspaceScores('ws-andes'))
          .thenAnswer((_) => wsCtrl.stream);
      when(() => repo.watchPublicScores()).thenAnswer((_) => pubCtrl.stream);
      when(
        () => repo.createScore(
          workspaceId: any(named: 'workspaceId'),
          title: any(named: 'title'),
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
    });

    blocTest<ScoresBloc, ScoresState>(
      'filters private scores by author and merges public workspace scores into effectivePublicScores',
      build: () => ScoresBloc(scoresRepository: repo),
      act: (bloc) async {
        bloc.add(const ScoresWorkspaceSubscribed('ws-andes'));
        await Future<void>.delayed(Duration.zero);
        wsCtrl.add([publicScore, privateScoreByOther]);
        pubCtrl.add(const []);
      },
      verify: (bloc) {
        expect(bloc.state.visibleWorkspaceScores('u1').length, 1);
        expect(bloc.state.visibleWorkspaceScores('u2').length, 2);
        expect(bloc.state.effectivePublicScores.single.id, 'sc-pub');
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
