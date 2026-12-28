import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/features/attention_center/domain/entities/audit_entry_entity.dart';

class AuditEntryModel extends AuditEntryEntity {
  const AuditEntryModel({
    required super.id,
    required super.workspaceId,
    required super.entityCollection,
    required super.entityId,
    required super.operation,
    required super.performedBy,
    required super.timestamp,
    required super.summary,
    super.version,
    super.isServerLedger,
  });

  factory AuditEntryModel.fromServerFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    required String workspaceId,
  }) {
    final data = doc.data() ?? const <String, dynamic>{};
    final collection = (data['entityCollection'] as String?) ?? 'workspace';
    final entityId = (data['entityId'] as String?) ?? doc.id;
    final op = AuditOperation.fromString(data['operation'] as String?);
    final afterState = data['afterState'] as Map<String, dynamic>?;
    final label = _extractLabel(collection, afterState) ?? entityId;

    return AuditEntryModel(
      id: doc.id,
      workspaceId: (data['workspaceId'] as String?) ?? workspaceId,
      entityCollection: collection,
      entityId: entityId,
      operation: op,
      performedBy: (data['performedBy'] as String?) ?? 'system',
      timestamp:
          (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      summary: label,
      version: (afterState?['version'] as num?)?.toInt(),
      isServerLedger: true,
    );
  }

  /// Synthesizes an audit timeline entry from any operational document's
  /// embedded Blueprint audit metadata (`createdBy/At`, `updatedBy/At`, `deletedBy/At`, `version`).
  factory AuditEntryModel.fromEmbeddedDocument(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    required String workspaceId,
    required String collectionName,
  }) {
    final data = doc.data() ?? const <String, dynamic>{};
    final isDeleted = (data['isDeleted'] as bool?) ?? false;
    final version = (data['version'] as num?)?.toInt() ?? 1;

    final AuditOperation operation;
    final String actor;
    final DateTime ts;

    if (isDeleted) {
      operation = AuditOperation.softDelete;
      actor = (data['deletedBy'] as String?) ??
          (data['updatedBy'] as String?) ??
          (data['createdBy'] as String?) ??
          'system';
      ts = (data['deletedAt'] as Timestamp?)?.toDate() ??
          (data['updatedAt'] as Timestamp?)?.toDate() ??
          DateTime.now();
    } else if (version > 1) {
      operation = AuditOperation.update;
      actor = (data['updatedBy'] as String?) ??
          (data['createdBy'] as String?) ??
          'system';
      ts = (data['updatedAt'] as Timestamp?)?.toDate() ??
          (data['createdAt'] as Timestamp?)?.toDate() ??
          DateTime.now();
    } else {
      operation = AuditOperation.create;
      actor = (data['createdBy'] as String?) ?? 'system';
      ts = (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    }

    final label = _extractLabel(collectionName, data) ?? doc.id;

    return AuditEntryModel(
      id: 'emb_${collectionName}_${doc.id}_v$version',
      workspaceId: workspaceId,
      entityCollection: collectionName,
      entityId: doc.id,
      operation: operation,
      performedBy: actor,
      timestamp: ts,
      summary: label,
      version: version,
      isServerLedger: false,
    );
  }

  static String? _extractLabel(
    String collection,
    Map<String, dynamic>? data,
  ) {
    if (data == null) return null;
    switch (collection) {
      case 'notes':
        final title = (data['title'] as String?)?.trim();
        return (title != null && title.isNotEmpty) ? title : 'Untitled Note';
      case 'expenses':
        final desc = (data['description'] as String?)?.trim();
        final cur = (data['originalCurrency'] as String?) ?? '';
        final amt = (data['originalAmount'] as num?)?.toDouble();
        if (desc != null && desc.isNotEmpty && amt != null) {
          return '$desc ($cur ${amt.toStringAsFixed(2)})';
        }
        return desc;
      case 'budgets':
        final period = (data['period'] as String?) ?? '';
        final cur = (data['currency'] as String?) ?? '';
        final cap = (data['monthlyCap'] as num?)?.toDouble();
        return 'Budget $period • $cur ${cap?.toStringAsFixed(2) ?? ''}';
      case 'settlements':
        final cur = (data['currency'] as String?) ?? '';
        final amt = (data['amount'] as num?)?.toDouble();
        return 'Settlement $cur ${amt?.toStringAsFixed(2) ?? ''}';
      case 'scores':
        final title = (data['title'] as String?)?.trim();
        final overall = (data['overallScore'] as num?)?.toDouble();
        if (title != null && title.isNotEmpty && overall != null) {
          return '$title (${overall.toStringAsFixed(1)}/10)';
        }
        return title;
      default:
        return (data['name'] as String?) ?? (data['title'] as String?);
    }
  }
}
