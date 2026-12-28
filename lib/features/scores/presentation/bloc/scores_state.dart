import 'package:equatable/equatable.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';

enum ScoresLoadStatus { initial, loading, loaded, failure }

class ScoresState extends Equatable {
  const ScoresState({
    this.status = ScoresLoadStatus.initial,
    this.workspaceId,
    this.workspaceScores = const <ScoreEntity>[],
    this.publicScores = const <ScoreEntity>[],
    this.isSubmitting = false,
    this.errorMessage,
    this.successMessage,
  });

  final ScoresLoadStatus status;
  final String? workspaceId;
  final List<ScoreEntity> workspaceScores;
  final List<ScoreEntity> publicScores;
  final bool isSubmitting;
  final String? errorMessage;
  final String? successMessage;

  /// Filters workspace scores respecting `private` visibility (author-only).
  List<ScoreEntity> visibleWorkspaceScores(String? currentUid) {
    return workspaceScores
        .where(
          (s) =>
              !s.isDeleted &&
              (s.visibility != ScoreVisibility.private ||
                  s.createdBy == currentUid),
        )
        .toList(growable: false);
  }

  /// Combines globally synced `public_scores` with workspace scores marked
  /// `visibility == public` (deduped by ID) so public previews work both
  /// on Spark and once Sprint 7 Cloud Functions populate `public_scores`.
  List<ScoreEntity> get effectivePublicScores {
    final byId = <String, ScoreEntity>{};
    for (final s in publicScores) {
      if (!s.isDeleted) byId[s.id] = s;
    }
    for (final s in workspaceScores) {
      if (!s.isDeleted && s.visibility == ScoreVisibility.public) {
        byId.putIfAbsent(s.id, () => s);
      }
    }
    final merged = byId.values.toList()
      ..sort(
        (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
      );
    return merged;
  }

  ScoreEntity? findById(String scoreId) {
    for (final s in effectivePublicScores) {
      if (s.id == scoreId) return s;
    }
    for (final s in workspaceScores) {
      if (s.id == scoreId) return s;
    }
    return null;
  }

  ScoresState copyWith({
    ScoresLoadStatus? status,
    String? workspaceId,
    bool clearWorkspaceId = false,
    List<ScoreEntity>? workspaceScores,
    List<ScoreEntity>? publicScores,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return ScoresState(
      status: status ?? this.status,
      workspaceId: clearWorkspaceId ? null : (workspaceId ?? this.workspaceId),
      workspaceScores: workspaceScores ?? this.workspaceScores,
      publicScores: publicScores ?? this.publicScores,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        workspaceId,
        workspaceScores,
        publicScores,
        isSubmitting,
        errorMessage,
        successMessage,
      ];
}
