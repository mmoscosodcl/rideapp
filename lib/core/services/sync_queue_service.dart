import 'package:hive/hive.dart';
import 'package:rideapp/core/services/pending_job.dart';

typedef PendingJobHandler = Future<void> Function(PendingJob job);

/// Persistent FIFO queue for offline binary/API jobs backed by a Hive box
/// (with an optional in-memory fallback for unit tests).
class SyncQueueService {
  SyncQueueService({
    Box<PendingJob>? box,
    Map<String, PendingJobHandler>? handlers,
    this.maxRetries = 3,
  })  : _box = box,
        _handlers = <String, PendingJobHandler>{...?handlers};

  static const String boxName = 'rideapp_sync_queue';

  final Box<PendingJob>? _box;
  final List<PendingJob> _memoryJobs = <PendingJob>[];
  final Map<String, PendingJobHandler> _handlers;
  final int maxRetries;

  void registerHandler(String actionType, PendingJobHandler handler) {
    _handlers[actionType] = handler;
  }

  List<PendingJob> getPendingJobs() {
    final items = _box != null ? _box.values.toList() : List<PendingJob>.from(_memoryJobs);
    items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  int get pendingCount => _box?.length ?? _memoryJobs.length;

  Future<void> enqueue(PendingJob job) async {
    if (_box != null) {
      await _box.put(job.id, job);
    } else {
      _memoryJobs.removeWhere((j) => j.id == job.id);
      _memoryJobs.add(job);
    }
  }

  Future<void> remove(String jobId) async {
    if (_box != null) {
      await _box.delete(jobId);
    } else {
      _memoryJobs.removeWhere((j) => j.id == jobId);
    }
  }

  /// Processes queued jobs sequentially in FIFO order.
  /// Returns the number of successfully processed jobs.
  Future<int> drainQueue() async {
    int processed = 0;
    final snapshot = getPendingJobs();

    for (final job in snapshot) {
      final handler = _handlers[job.actionType];
      if (handler == null) {
        continue;
      }

      try {
        await handler(job);
        await remove(job.id);
        processed++;
      } catch (_) {
        final nextRetries = job.retryCount + 1;
        if (nextRetries >= maxRetries) {
          await remove(job.id);
        } else {
          await enqueue(job.copyWith(retryCount: nextRetries));
        }
      }
    }

    return processed;
  }
}
