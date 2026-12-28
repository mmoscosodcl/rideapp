import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/features/budgets/domain/entities/budget_entity.dart';

class BudgetModel extends BudgetEntity {
  const BudgetModel({
    required super.id,
    required super.workspaceId,
    super.categoryId,
    required super.monthlyCap,
    required super.currency,
    super.alertThresholdPercentage,
    required super.period,
    required super.createdBy,
    super.createdAt,
    required super.updatedBy,
    super.updatedAt,
    super.deletedBy,
    super.deletedAt,
    super.isDeleted,
    super.version,
  });

  factory BudgetModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    required String workspaceId,
  }) {
    final data = doc.data() ?? const <String, dynamic>{};
    return BudgetModel.fromMap(data, id: doc.id, workspaceId: workspaceId);
  }

  factory BudgetModel.fromMap(
    Map<String, dynamic> data, {
    required String id,
    required String workspaceId,
  }) {
    final rawCategoryId = data['categoryId'] as String?;
    return BudgetModel(
      id: (data['id'] as String?) ?? id,
      workspaceId: (data['workspaceId'] as String?) ?? workspaceId,
      categoryId: (rawCategoryId != null && rawCategoryId.trim().isNotEmpty)
          ? rawCategoryId
          : null,
      monthlyCap: (data['monthlyCap'] as num?)?.toDouble() ?? 0.0,
      currency: ((data['currency'] as String?) ?? 'USD').toUpperCase(),
      alertThresholdPercentage:
          (data['alertThresholdPercentage'] as num?)?.toDouble() ?? 0.85,
      period: (data['period'] as String?) ??
          BudgetEntity.formatPeriod(DateTime.now()),
      createdBy: (data['createdBy'] as String?) ?? '',
      createdAt: _parseDateTime(data['createdAt']),
      updatedBy: (data['updatedBy'] as String?) ?? '',
      updatedAt: _parseDateTime(data['updatedAt']),
      deletedBy: data['deletedBy'] as String?,
      deletedAt: _parseDateTime(data['deletedAt']),
      isDeleted: (data['isDeleted'] as bool?) ?? false,
      version: (data['version'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toCreateFirestore() {
    return <String, dynamic>{
      'id': id,
      'workspaceId': workspaceId,
      'categoryId': categoryId,
      'monthlyCap': monthlyCap,
      'currency': currency.toUpperCase(),
      'alertThresholdPercentage': alertThresholdPercentage,
      'period': period,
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

  static Map<String, dynamic> toUpdateFirestore({
    required String? categoryId,
    required double monthlyCap,
    required String currency,
    required double alertThresholdPercentage,
    required String period,
    required String actorUid,
    required int nextVersion,
  }) {
    return <String, dynamic>{
      'categoryId': categoryId,
      'monthlyCap': monthlyCap,
      'currency': currency.toUpperCase(),
      'alertThresholdPercentage': alertThresholdPercentage,
      'period': period,
      'updatedBy': actorUid,
      'updatedAt': FieldValue.serverTimestamp(),
      'version': nextVersion,
    };
  }

  static Map<String, dynamic> toSoftDeleteFirestore({
    required BudgetEntity budget,
    required String actorUid,
  }) {
    return <String, dynamic>{
      'updatedBy': actorUid,
      'updatedAt': FieldValue.serverTimestamp(),
      'deletedBy': actorUid,
      'deletedAt': FieldValue.serverTimestamp(),
      'isDeleted': true,
      'version': budget.version + 1,
    };
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
