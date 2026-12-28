import 'package:equatable/equatable.dart';

/// Threshold state for a monthly budget cap (Blueprint Section 2.D).
enum BudgetAlertLevel {
  normal,
  warning,
  exceeded,
}

/// Domain entity representing `workspaces/{wsId}/budgets/{budgetId}`.
class BudgetEntity extends Equatable {
  const BudgetEntity({
    required this.id,
    required this.workspaceId,
    this.categoryId,
    required this.monthlyCap,
    required this.currency,
    this.alertThresholdPercentage = 0.85,
    required this.period,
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

  /// Null means an overall monthly cap across all workspace expenses.
  final String? categoryId;
  final double monthlyCap;
  final String currency;

  /// Fractional threshold between `0.0` and `1.0` (e.g. `0.85` = 85%).
  final double alertThresholdPercentage;

  /// Billing period in `YYYY-MM` format (e.g. `2026-12`).
  final String period;

  final String createdBy;
  final DateTime? createdAt;
  final String updatedBy;
  final DateTime? updatedAt;
  final String? deletedBy;
  final DateTime? deletedAt;
  final bool isDeleted;
  final int version;

  BudgetEntity copyWith({
    String? categoryId,
    bool clearCategoryId = false,
    double? monthlyCap,
    String? currency,
    double? alertThresholdPercentage,
    String? period,
    String? updatedBy,
    DateTime? updatedAt,
    String? deletedBy,
    DateTime? deletedAt,
    bool? isDeleted,
    int? version,
  }) {
    return BudgetEntity(
      id: id,
      workspaceId: workspaceId,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      monthlyCap: monthlyCap ?? this.monthlyCap,
      currency: currency ?? this.currency,
      alertThresholdPercentage:
          alertThresholdPercentage ?? this.alertThresholdPercentage,
      period: period ?? this.period,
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

  /// Formats a [DateTime] into the canonical `YYYY-MM` budget period key.
  static String formatPeriod(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year}-$month';
  }

  @override
  List<Object?> get props => [
        id,
        workspaceId,
        categoryId,
        monthlyCap,
        currency,
        alertThresholdPercentage,
        period,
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

/// Computed spend progress and alert status for a [BudgetEntity].
class BudgetStatus extends Equatable {
  const BudgetStatus({
    required this.budget,
    required this.spentAmount,
    required this.remainingAmount,
    required this.ratio,
    required this.alertLevel,
  });

  factory BudgetStatus.compute({
    required BudgetEntity budget,
    required double spentAmount,
  }) {
    final safeSpent = spentAmount < 0 ? 0.0 : spentAmount;
    final ratio = budget.monthlyCap > 0 ? safeSpent / budget.monthlyCap : 0.0;
    final remaining = budget.monthlyCap - safeSpent;
    final level = ratio >= 1.0
        ? BudgetAlertLevel.exceeded
        : (ratio >= budget.alertThresholdPercentage
            ? BudgetAlertLevel.warning
            : BudgetAlertLevel.normal);

    return BudgetStatus(
      budget: budget,
      spentAmount: (safeSpent * 100).round() / 100,
      remainingAmount: (remaining * 100).round() / 100,
      ratio: ratio,
      alertLevel: level,
    );
  }

  final BudgetEntity budget;
  final double spentAmount;
  final double remainingAmount;
  final double ratio;
  final BudgetAlertLevel alertLevel;

  double get clampedProgress => ratio.clamp(0.0, 1.0);

  @override
  List<Object?> get props => [
        budget,
        spentAmount,
        remainingAmount,
        ratio,
        alertLevel,
      ];
}
