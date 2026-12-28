import 'package:equatable/equatable.dart';
import 'package:hive/hive.dart';

/// Action types supported by the offline FIFO queue (Blueprint Section 5).
class PendingJobAction {
  const PendingJobAction._();

  static const String uploadMedia = 'UPLOAD_MEDIA';
  static const String reverseGeocode = 'REVERSE_GEOCODE';
  static const String resolveFx = 'RESOLVE_FX';
  static const String auditAppend = 'AUDIT_APPEND';
}

/// Offline-persisted FIFO task queued when binary/API operations cannot run offline.
class PendingJob extends Equatable {
  const PendingJob({
    required this.id,
    required this.actionType,
    required this.payload,
    required this.createdAt,
    this.retryCount = 0,
  });

  final String id;
  final String actionType;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final int retryCount;

  PendingJob copyWith({int? retryCount}) {
    return PendingJob(
      id: id,
      actionType: actionType,
      payload: payload,
      createdAt: createdAt,
      retryCount: retryCount ?? this.retryCount,
    );
  }

  @override
  List<Object?> get props => [id, actionType, payload, createdAt, retryCount];
}

/// Manual Hive TypeAdapter (`typeId: 0`) matching Blueprint Section 5 without
/// requiring codegen build_runner overhead.
class PendingJobAdapter extends TypeAdapter<PendingJob> {
  @override
  final int typeId = 0;

  @override
  PendingJob read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    final rawPayload = fields[2];
    final payload = rawPayload is Map
        ? Map<String, dynamic>.from(rawPayload)
        : <String, dynamic>{};

    return PendingJob(
      id: fields[0] as String,
      actionType: fields[1] as String,
      payload: payload,
      createdAt: DateTime.fromMillisecondsSinceEpoch(fields[3] as int),
      retryCount: (fields[4] as int?) ?? 0,
    );
  }

  @override
  void write(BinaryWriter writer, PendingJob obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.actionType)
      ..writeByte(2)
      ..write(obj.payload)
      ..writeByte(3)
      ..write(obj.createdAt.millisecondsSinceEpoch)
      ..writeByte(4)
      ..write(obj.retryCount);
  }
}
