import 'package:equatable/equatable.dart';

/// Expense split modes defined in Blueprint Section 2.D & Section 3.
enum SplitType {
  equal('EQUAL'),
  exact('EXACT'),
  percentage('PERCENTAGE'),
  shares('SHARES');

  const SplitType(this.firestoreValue);

  final String firestoreValue;

  static SplitType fromString(String? value) {
    final normalized = value?.toUpperCase();
    return SplitType.values.firstWhere(
      (t) => t.firestoreValue == normalized,
      orElse: () => SplitType.equal,
    );
  }
}

/// Individual participant allocation inside an [ExpenseEntity].
class ExpenseSplit extends Equatable {
  const ExpenseSplit({
    required this.uid,
    required this.amount,
    this.percentage,
    this.shares,
  });

  final String uid;

  /// Allocated amount in the workspace's base currency.
  final double amount;
  final double? percentage;
  final double? shares;

  @override
  List<Object?> get props => [uid, amount, percentage, shares];
}

/// Domain entity representing `workspaces/{wsId}/expenses/{expenseId}`.
class ExpenseEntity extends Equatable {
  const ExpenseEntity({
    required this.id,
    required this.workspaceId,
    required this.description,
    required this.paidByUid,
    required this.originalAmount,
    required this.originalCurrency,
    required this.exchangeRateAtEntry,
    required this.baseCurrencyAmount,
    required this.splitType,
    required this.splits,
    required this.categoryId,
    this.receiptUrl,
    required this.expenseDate,
    required this.createdBy,
    this.createdAt,
    required this.updatedBy,
    this.updatedAt,
    this.deletedBy,
    this.deletedAt,
    this.isDeleted = false,
    this.version = 1,
  });

  final String id;
  final String workspaceId;
  final String description;
  final String paidByUid;
  final double originalAmount;
  final String originalCurrency;
  final double exchangeRateAtEntry;
  final double baseCurrencyAmount;
  final SplitType splitType;
  final List<ExpenseSplit> splits;
  final String categoryId;
  final String? receiptUrl;
  final DateTime expenseDate;
  final String createdBy;
  final DateTime? createdAt;
  final String updatedBy;
  final DateTime? updatedAt;
  final String? deletedBy;
  final DateTime? deletedAt;
  final bool isDeleted;
  final int version;

  /// Canonical `YYYY-MM` period derived from [expenseDate].
  String get period {
    final month = expenseDate.month.toString().padLeft(2, '0');
    return '${expenseDate.year}-$month';
  }

  ExpenseEntity copyWith({
    String? description,
    String? paidByUid,
    double? originalAmount,
    String? originalCurrency,
    double? exchangeRateAtEntry,
    double? baseCurrencyAmount,
    SplitType? splitType,
    List<ExpenseSplit>? splits,
    String? categoryId,
    String? receiptUrl,
    DateTime? expenseDate,
    String? updatedBy,
    DateTime? updatedAt,
    String? deletedBy,
    DateTime? deletedAt,
    bool? isDeleted,
    int? version,
  }) {
    return ExpenseEntity(
      id: id,
      workspaceId: workspaceId,
      description: description ?? this.description,
      paidByUid: paidByUid ?? this.paidByUid,
      originalAmount: originalAmount ?? this.originalAmount,
      originalCurrency: originalCurrency ?? this.originalCurrency,
      exchangeRateAtEntry: exchangeRateAtEntry ?? this.exchangeRateAtEntry,
      baseCurrencyAmount: baseCurrencyAmount ?? this.baseCurrencyAmount,
      splitType: splitType ?? this.splitType,
      splits: splits ?? this.splits,
      categoryId: categoryId ?? this.categoryId,
      receiptUrl: receiptUrl ?? this.receiptUrl,
      expenseDate: expenseDate ?? this.expenseDate,
      createdBy: createdBy,
      createdAt: createdAt,
      updatedBy: updatedBy ?? this.updatedBy,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedBy: deletedBy ?? this.deletedBy,
      deletedAt: deletedAt ?? this.deletedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      version: version ?? this.version,
    );
  }

  @override
  List<Object?> get props => [
        id,
        workspaceId,
        description,
        paidByUid,
        originalAmount,
        originalCurrency,
        exchangeRateAtEntry,
        baseCurrencyAmount,
        splitType,
        splits,
        categoryId,
        receiptUrl,
        expenseDate,
        createdBy,
        createdAt,
        updatedBy,
        updatedAt,
        deletedBy,
        deletedAt,
        isDeleted,
        version,
      ];
}
