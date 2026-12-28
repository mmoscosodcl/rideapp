import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rideapp/core/services/pending_job.dart';
import 'package:rideapp/core/services/sync_queue_service.dart';

abstract class SyncQueueEvent extends Equatable {
  const SyncQueueEvent();

  @override
  List<Object?> get props => [];
}

class SyncQueueStarted extends SyncQueueEvent {
  const SyncQueueStarted();
}

class SyncQueueConnectivityChanged extends SyncQueueEvent {
  const SyncQueueConnectivityChanged(this.isOnline);

  final bool isOnline;

  @override
  List<Object?> get props => [isOnline];
}

class SyncQueueJobEnqueued extends SyncQueueEvent {
  const SyncQueueJobEnqueued(this.job);

  final PendingJob job;

  @override
  List<Object?> get props => [job];
}

class SyncQueueDrainRequested extends SyncQueueEvent {
  const SyncQueueDrainRequested();
}

class SyncQueueState extends Equatable {
  const SyncQueueState({
    this.isOnline = true,
    this.pendingCount = 0,
    this.isDraining = false,
    this.processedTotal = 0,
  });

  final bool isOnline;
  final int pendingCount;
  final bool isDraining;
  final int processedTotal;

  SyncQueueState copyWith({
    bool? isOnline,
    int? pendingCount,
    bool? isDraining,
    int? processedTotal,
  }) {
    return SyncQueueState(
      isOnline: isOnline ?? this.isOnline,
      pendingCount: pendingCount ?? this.pendingCount,
      isDraining: isDraining ?? this.isDraining,
      processedTotal: processedTotal ?? this.processedTotal,
    );
  }

  @override
  List<Object?> get props => [isOnline, pendingCount, isDraining, processedTotal];
}

class SyncQueueBloc extends Bloc<SyncQueueEvent, SyncQueueState> {
  SyncQueueBloc({
    required SyncQueueService queueService,
    Connectivity? connectivity,
    Stream<List<ConnectivityResult>>? connectivityStream,
  })  : _queueService = queueService,
        _connectivity = connectivity ?? Connectivity(),
        _connectivityStreamOverride = connectivityStream,
        super(SyncQueueState(pendingCount: queueService.pendingCount)) {
    on<SyncQueueStarted>(_onStarted);
    on<SyncQueueConnectivityChanged>(_onConnectivityChanged);
    on<SyncQueueJobEnqueued>(_onJobEnqueued);
    on<SyncQueueDrainRequested>(_onDrainRequested);
  }

  final SyncQueueService _queueService;
  final Connectivity _connectivity;
  final Stream<List<ConnectivityResult>>? _connectivityStreamOverride;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  static bool isConnectedResults(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  Future<void> _onStarted(
    SyncQueueStarted event,
    Emitter<SyncQueueState> emit,
  ) async {
    await _connectivitySub?.cancel();

    try {
      final initial = await _connectivity.checkConnectivity();
      final online = isConnectedResults(initial);
      emit(
        state.copyWith(
          isOnline: online,
          pendingCount: _queueService.pendingCount,
        ),
      );
      if (online && _queueService.pendingCount > 0) {
        add(const SyncQueueDrainRequested());
      }
    } catch (_) {
      // Fallback safely in headless test environments.
    }

    final stream =
        _connectivityStreamOverride ?? _connectivity.onConnectivityChanged;
    _connectivitySub = stream.listen(
      (results) =>
          add(SyncQueueConnectivityChanged(isConnectedResults(results))),
      onError: (_) {},
    );
  }

  Future<void> _onConnectivityChanged(
    SyncQueueConnectivityChanged event,
    Emitter<SyncQueueState> emit,
  ) async {
    emit(
      state.copyWith(
        isOnline: event.isOnline,
        pendingCount: _queueService.pendingCount,
      ),
    );
    if (event.isOnline && _queueService.pendingCount > 0) {
      add(const SyncQueueDrainRequested());
    }
  }

  Future<void> _onJobEnqueued(
    SyncQueueJobEnqueued event,
    Emitter<SyncQueueState> emit,
  ) async {
    await _queueService.enqueue(event.job);
    emit(state.copyWith(pendingCount: _queueService.pendingCount));
    if (state.isOnline) {
      add(const SyncQueueDrainRequested());
    }
  }

  Future<void> _onDrainRequested(
    SyncQueueDrainRequested event,
    Emitter<SyncQueueState> emit,
  ) async {
    if (state.isDraining || !state.isOnline) return;
    emit(state.copyWith(isDraining: true));
    final processed = await _queueService.drainQueue();
    emit(
      state.copyWith(
        isDraining: false,
        pendingCount: _queueService.pendingCount,
        processedTotal: state.processedTotal + processed,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _connectivitySub?.cancel();
    return super.close();
  }
}
