import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/features/budgets/domain/entities/settlement_entity.dart';

class SettlementModel extends SettlementEntity {
  const SettlementModel({
    required super.id,
    required super.workspaceId,
    required super.payerUid,
    required super.payeeUid,
    required super.amount,
    required super.currency,
    super.note,
    required super.settledAt,
    required super.createdBy,
    super.createdAt,
    required super.updatedBy,
    super.updatedAt,
    super.isDeleted,
    super.version,
  });

  factory SettlementModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    required String workspaceId,
  }) {
    final data = doc.data() ?? const <String, dynamic>{};
    return SettlementModel.fromMap(data, id: doc.id, workspaceId: workspaceId);
  }

  factory SettlementModel.fromMap(
    Map<String, dynamic> data, {
    required String id,
    required String workspaceId,
  }) {
    final rawNote = data['note'] as String?;
    return SettlementModel(
      id: (data['id'] as String?) ?? id,
      workspaceId: (data['workspaceId'] as String?) ?? workspaceId,
      payerUid: (data['payerUid'] as String?) ?? '',
      payeeUid: (data['payeeUid'] as String?) ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      currency: ((data['currency'] as String?) ?? 'USD').toUpperCase(),
      note: (rawNote != null && rawNote.trim().isNotEmpty) ? rawNote : null,
      settledAt: _parseDateTime(data['settledAt']) ?? DateTime.now(),
      createdBy: (data['createdBy'] as String?) ?? '',
      createdAt: _parseDateTime(data['createdAt']),
      updatedBy: (data['updatedBy'] as String?) ?? '',
      updatedAt: _parseDateTime(data['updatedAt']),
      isDeleted: (data['isDeleted'] as bool?) ?? false,
      version: (data['version'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toCreateFirestore() {
    final trimmedNote = note?.trim();
    return <String, dynamic>{
      'id': id,
      'workspaceId': workspaceId,
      'payerUid': payerUid,
      'payeeUid': payeeUid,
      'amount': amount,
      'currency': currency.toUpperCase(),
      'note': (trimmedNote != null && trimmedNote.isNotEmpty)
          ? trimmedNote
          : null,
      'settledAt': FieldValue.serverTimestamp(),
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedBy': updatedBy,
      'updatedAt': FieldValue.serverTimestamp(),
      'deletedBy': null,
      'deletedAt': null,
      'isDeleted': false,
      'version': 1,
    };
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
