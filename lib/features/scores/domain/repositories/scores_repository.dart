import 'package:rideapp/features/media_gps/domain/entities/spatial_metadata.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';

abstract class ScoresRepository {
  Stream<List<ScoreEntity>> watchWorkspaceScores(String workspaceId);

  Stream<List<ScoreEntity>> watchPublicScores();

  Future<ScoreEntity?> getPublicScoreById(
    String scoreId, {
    String? fallbackWorkspaceId,
  });

  Future<ScoreEntity> createScore({
    required String workspaceId,
    required String title,
    required double overallScore,
    required Map<String, double> ratings,
    required Map<String, double> weights,
    String? review,
    required ScoreVisibility visibility,
    String? photoCleanUrl,
    String? photoWatermarkedUrl,
    SpatialMetadata? location,
    required String authorDisplayName,
    required String actorUid,
  });

  Future<void> softDeleteScore({
    required ScoreEntity score,
    required String actorUid,
  });
}
