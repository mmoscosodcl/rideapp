import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/features/budgets/domain/entities/expense_entity.dart';

class ExpenseModel extends ExpenseEntity {
  const ExpenseModel({
    required super.id,
    required super.workspaceId,
    required super.description,
    required super.paidByUid,
    required super.originalAmount,
    required super.originalCurrency,
    required super.exchangeRateAtEntry,
    required super.baseCurrencyAmount,
    required super.splitType,
    required super.splits,
    required super.categoryId,
    super.receiptUrl,
    required super.expenseDate,
    required super.createdBy,
    super.createdAt,
    required super.updatedBy,
    super.updatedAt,
    super.deletedBy,
    super.deletedAt,
    super.isDeleted,
    super.version,
  });

  factory ExpenseModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    required String workspaceId,
  }) {
    final data = doc.data() ?? const <String, dynamic>{};
    return ExpenseModel.fromMap(data, id: doc.id, workspaceId: workspaceId);
  }

  factory ExpenseModel.fromMap(
    Map<String, dynamic> data, {
    required String id,
    required String workspaceId,
  }) {
    final rawSplits = data['splits'];
    final splits = <ExpenseSplit>[];
    if (rawSplits is List) {
      for (final item in rawSplits) {
        if (item is Map) {
          final uid = (item['uid'] as String?) ?? '';
          final amount = (item['amount'] as num?)?.toDouble() ?? 0.0;
          if (uid.isNotEmpty) {
            splits.add(
              ExpenseSplit(
                uid: uid,
                amount: amount,
                percentage: (item['percentage'] as num?)?.toDouble(),
                shares: (item['shares'] as num?)?.toDouble(),
              ),
            );
          }
        }
      }
    }

    final rawReceipt = data['receiptUrl'] as String?;

    return ExpenseModel(
      id: (data['id'] as String?) ?? id,
      workspaceId: (data['workspaceId'] as String?) ?? workspaceId,
      description: (data['description'] as String?) ?? '',
      paidByUid: (data['paidByUid'] as String?) ?? '',
      originalAmount: (data['originalAmount'] as num?)?.toDouble() ?? 0.0,
      originalCurrency:
          ((data['originalCurrency'] as String?) ?? 'USD').toUpperCase(),
      exchangeRateAtEntry:
          (data['exchangeRateAtEntry'] as num?)?.toDouble() ?? 1.0,
      baseCurrencyAmount:
          (data['baseCurrencyAmount'] as num?)?.toDouble() ?? 0.0,
      splitType: SplitType.fromString(data['splitType'] as String?),
      splits: splits,
      categoryId: (data['categoryId'] as String?) ?? 'general',
      receiptUrl: (rawReceipt != null && rawReceipt.trim().isNotEmpty)
          ? rawReceipt
          : null,
      expenseDate: _parseDateTime(data['expenseDate']) ?? DateTime.now(),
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
      'description': description,
      'paidByUid': paidByUid,
      'originalAmount': originalAmount,
      'originalCurrency': originalCurrency.toUpperCase(),
      'exchangeRateAtEntry': exchangeRateAtEntry,
      'baseCurrencyAmount': baseCurrencyAmount,
      'splitType': splitType.firestoreValue,
      'splits': splits
          .map(
            (s) => <String, dynamic>{
              'uid': s.uid,
              'amount': s.amount,
              if (s.percentage != null) 'percentage': s.percentage,
              if (s.shares != null) 'shares': s.shares,
            },
          )
          .toList(growable: false),
      'categoryId': categoryId,
      'receiptUrl': receiptUrl,
      'expenseDate': Timestamp.fromDate(expenseDate),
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

  static Map<String, dynamic> toSoftDeleteFirestore({
    required ExpenseEntity expense,
    required String actorUid,
  }) {
    return <String, dynamic>{
      'updatedBy': actorUid,
      'updatedAt': FieldValue.serverTimestamp(),
      'deletedBy': actorUid,
      'deletedAt': FieldValue.serverTimestamp(),
      'isDeleted': true,
      'version': expense.version + 1,
    };
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
