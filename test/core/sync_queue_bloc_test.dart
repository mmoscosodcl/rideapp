import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rideapp/core/services/pending_job.dart';
import 'package:rideapp/core/services/sync_queue_bloc.dart';
import 'package:rideapp/core/services/sync_queue_service.dart';

void main() {
  group('SyncQueueService FIFO & Retry', () {
    test('processes enqueued jobs strictly in FIFO order', () async {
      final executed = <String>[];
      final queue = SyncQueueService(
        handlers: {
          PendingJobAction.reverseGeocode: (job) async {
            executed.add(job.id);
          },
        },
      );

      await queue.enqueue(
        PendingJob(
          id: 'job-2',
          actionType: PendingJobAction.reverseGeocode,
          payload: const {'lat': -33.45},
          createdAt: DateTime(2026, 12, 27, 10, 2),
        ),
      );
      await queue.enqueue(
        PendingJob(
          id: 'job-1',
          actionType: PendingJobAction.reverseGeocode,
          payload: const {'lat': -33.44},
          createdAt: DateTime(2026, 12, 27, 10, 1),
        ),
      );

      final count = await queue.drainQueue();
      expect(count, 2);
      expect(executed, <String>['job-1', 'job-2']);
      expect(queue.pendingCount, 0);
    });

    test('increments retryCount on failure and evicts after maxRetries',
        () async {
      final queue = SyncQueueService(
        maxRetries: 2,
        handlers: {
          PendingJobAction.uploadMedia: (_) async {
            throw Exception('Network error');
          },
        },
      );

      await queue.enqueue(
        PendingJob(
          id: 'job-fail',
          actionType: PendingJobAction.uploadMedia,
          payload: const {'path': '/tmp/a.jpg'},
          createdAt: DateTime(2026, 12, 27, 10, 0),
        ),
      );

      await queue.drainQueue();
      expect(queue.pendingCount, 1);
      expect(queue.getPendingJobs().first.retryCount, 1);

      await queue.drainQueue();
      expect(queue.pendingCount, 0);
    });
  });

  group('SyncQueueBloc', () {
    late StreamController<List<ConnectivityResult>> connectivityController;

    setUp(() {
      connectivityController =
          StreamController<List<ConnectivityResult>>.broadcast();
    });

    tearDown(() async {
      await connectivityController.close();
    });

    blocTest<SyncQueueBloc, SyncQueueState>(
      'holds queued jobs offline and automatically drains when network returns',
      build: () {
        final service = SyncQueueService(
          handlers: {
            PendingJobAction.resolveFx: (_) async {},
          },
        );
        return SyncQueueBloc(
          queueService: service,
          connectivityStream: connectivityController.stream,
        );
      },
      act: (bloc) async {
        bloc.add(const SyncQueueConnectivityChanged(false));
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          SyncQueueJobEnqueued(
            PendingJob(
              id: 'fx-1',
              actionType: PendingJobAction.resolveFx,
              payload: const {'from': 'CLP', 'to': 'USD'},
              createdAt: DateTime(2026, 12, 27, 12, 0),
            ),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(const SyncQueueConnectivityChanged(true));
      },
      expect: () => [
        const SyncQueueState(isOnline: false, pendingCount: 0),
        const SyncQueueState(isOnline: false, pendingCount: 1),
        const SyncQueueState(isOnline: true, pendingCount: 1),
        const SyncQueueState(
          isOnline: true,
          pendingCount: 1,
          isDraining: true,
        ),
        const SyncQueueState(
          isOnline: true,
          pendingCount: 0,
          isDraining: false,
          processedTotal: 1,
        ),
      ],
    );
  });
}
