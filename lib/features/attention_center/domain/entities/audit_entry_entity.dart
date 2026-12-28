import 'package:equatable/equatable.dart';

/// Immutable audit operations defined in Blueprint Section 2.G & Section 7.
enum AuditOperation {
  create('CREATE'),
  update('UPDATE'),
  softDelete('SOFT_DELETE');

  const AuditOperation(this.firestoreValue);

  final String firestoreValue;

  static AuditOperation fromString(String? value) {
    final normalized = value?.toUpperCase();
    return AuditOperation.values.firstWhere(
      (op) => op.firestoreValue == normalized,
      orElse: () => AuditOperation.update,
    );
  }
}

/// Domain entity representing either a server-written `workspaces/{wsId}/audit_logs/{logId}`
/// entry or a synthesized embedded-audit timeline entry on Spark.
class AuditEntryEntity extends Equatable {
  const AuditEntryEntity({
    required this.id,
    required this.workspaceId,
    required this.entityCollection,
    required this.entityId,
    required this.operation,
    required this.performedBy,
    required this.timestamp,
    required this.summary,
    this.version,
    this.isServerLedger = false,
  });

  final String id;
  final String workspaceId;
  final String entityCollection;
  final String entityId;
  final AuditOperation operation;
  final String performedBy;
  final DateTime timestamp;
  final String summary;
  final int? version;

  /// True when sourced from server-written `workspaces/{wsId}/audit_logs`;
  /// false when synthesized from embedded document audit metadata (Spark-safe).
  final bool isServerLedger;

  @override
  List<Object?> get props => [
        id,
        workspaceId,
        entityCollection,
        entityId,
        operation,
        performedBy,
        timestamp,
        summary,
        version,
        isServerLedger,
      ];
}
