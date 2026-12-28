import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/scores/domain/entities/score_entity.dart';
import 'package:rideapp/features/scores/domain/repositories/scores_repository.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_event.dart';
import 'package:rideapp/features/scores/presentation/bloc/scores_state.dart';

class ScoresBloc extends Bloc<ScoresEvent, ScoresState> {
  ScoresBloc({required ScoresRepository scoresRepository})
      : _repository = scoresRepository,
        super(const ScoresState()) {
    on<ScoresWorkspaceSubscribed>(_onWorkspaceSubscribed);
    on<ScoresCleared>(_onCleared);
    on<ScoresWorkspaceListUpdated>(_onWorkspaceListUpdated);
    on<ScoresPublicListUpdated>(_onPublicListUpdated);
    on<ScoresStreamFailed>(_onStreamFailed);
    on<ScoreCreateRequested>(_onCreateRequested);
    on<ScoreSoftDeleted>(_onSoftDeleted);
    on<ScoresFeedbackCleared>(_onFeedbackCleared);
  }

  final ScoresRepository _repository;

  StreamSubscription<List<ScoreEntity>>? _workspaceSub;
  StreamSubscription<List<ScoreEntity>>? _publicSub;

  Future<void> _cancelSubscriptions() async {
    await _workspaceSub?.cancel();
    await _publicSub?.cancel();
    _workspaceSub = null;
    _publicSub = null;
  }

  Future<void> _onWorkspaceSubscribed(
    ScoresWorkspaceSubscribed event,
    Emitter<ScoresState> emit,
  ) async {
    await _cancelSubscriptions();
    emit(
      state.copyWith(
        status: ScoresLoadStatus.loading,
        workspaceId: event.workspaceId,
        workspaceScores: const <ScoreEntity>[],
        clearError: true,
        clearSuccess: true,
      ),
    );

    _workspaceSub = _repository.watchWorkspaceScores(event.workspaceId).listen(
          (scores) => add(ScoresWorkspaceListUpdated(scores)),
          onError: (Object err) => add(ScoresStreamFailed(err.toString())),
        );
    _publicSub = _repository.watchPublicScores().listen(
          (scores) => add(ScoresPublicListUpdated(scores)),
          onError: (_) {},
        );
  }

  Future<void> _onCleared(
    ScoresCleared event,
    Emitter<ScoresState> emit,
  ) async {
    await _cancelSubscriptions();
    emit(const ScoresState());
  }

  void _onWorkspaceListUpdated(
    ScoresWorkspaceListUpdated event,
    Emitter<ScoresState> emit,
  ) {
    emit(
      state.copyWith(
        status: ScoresLoadStatus.loaded,
        workspaceScores: event.scores,
        clearError: true,
      ),
    );
  }

  void _onPublicListUpdated(
    ScoresPublicListUpdated event,
    Emitter<ScoresState> emit,
  ) {
    emit(
      state.copyWith(
        status: ScoresLoadStatus.loaded,
        publicScores: event.scores,
        clearError: true,
      ),
    );
  }

  void _onStreamFailed(
    ScoresStreamFailed event,
    Emitter<ScoresState> emit,
  ) {
    emit(
      state.copyWith(
        status: ScoresLoadStatus.failure,
        errorMessage: event.message,
      ),
    );
  }

  Future<void> _onCreateRequested(
    ScoreCreateRequested event,
    Emitter<ScoresState> emit,
  ) async {
    final wsId = state.workspaceId;
    if (wsId == null) return;
    emit(
      state.copyWith(isSubmitting: true, clearError: true, clearSuccess: true),
    );
    try {
      await _repository.createScore(
        workspaceId: wsId,
        title: event.title,
        overallScore: event.overallScore,
        ratings: event.ratings,
        weights: event.weights,
        review: event.review,
        visibility: event.visibility,
        photoCleanUrl: event.photoCleanUrl,
        photoWatermarkedUrl: event.photoWatermarkedUrl,
        location: event.location,
        authorDisplayName: event.authorDisplayName,
        actorUid: event.actorUid,
      );
      emit(
        state.copyWith(
          isSubmitting: false,
          successMessage: 'score_saved',
        ),
      );
    } on Failure catch (f) {
      emit(state.copyWith(isSubmitting: false, errorMessage: f.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onSoftDeleted(
    ScoreSoftDeleted event,
    Emitter<ScoresState> emit,
  ) async {
    emit(
      state.copyWith(isSubmitting: true, clearError: true, clearSuccess: true),
    );
    try {
      await _repository.softDeleteScore(
        score: event.score,
        actorUid: event.actorUid,
      );
      emit(state.copyWith(isSubmitting: false));
    } on Failure catch (f) {
      emit(state.copyWith(isSubmitting: false, errorMessage: f.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.toString()));
    }
  }

  void _onFeedbackCleared(
    ScoresFeedbackCleared event,
    Emitter<ScoresState> emit,
  ) {
    emit(state.copyWith(clearError: true, clearSuccess: true));
  }

  @override
  Future<void> close() async {
    await _cancelSubscriptions();
    return super.close();
  }
}
