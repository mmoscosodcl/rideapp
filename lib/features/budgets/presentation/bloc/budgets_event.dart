import 'package:equatable/equatable.dart';
import 'package:rideapp/features/budgets/domain/entities/budget_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/expense_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/settlement_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/workspace_category_entity.dart';

sealed class BudgetsEvent extends Equatable {
  const BudgetsEvent();

  @override
  List<Object?> get props => [];
}

final class BudgetsWorkspaceSubscribed extends BudgetsEvent {
  const BudgetsWorkspaceSubscribed(this.workspaceId);

  final String workspaceId;

  @override
  List<Object?> get props => [workspaceId];
}

final class BudgetsCleared extends BudgetsEvent {
  const BudgetsCleared();
}

final class BudgetsPeriodChanged extends BudgetsEvent {
  const BudgetsPeriodChanged(this.period);

  final String period;

  @override
  List<Object?> get props => [period];
}

final class BudgetUpsertRequested extends BudgetsEvent {
  const BudgetUpsertRequested({
    this.existingBudgetId,
    this.existingVersion = 0,
    this.categoryId,
    required this.monthlyCap,
    required this.currency,
    required this.alertThresholdPercentage,
    required this.period,
    required this.actorUid,
  });

  final String? existingBudgetId;
  final int existingVersion;
  final String? categoryId;
  final double monthlyCap;
  final String currency;
  final double alertThresholdPercentage;
  final String period;
  final String actorUid;

  @override
  List<Object?> get props => [
        existingBudgetId,
        existingVersion,
        categoryId,
        monthlyCap,
        currency,
        alertThresholdPercentage,
        period,
        actorUid,
      ];
}

final class BudgetSoftDeleted extends BudgetsEvent {
  const BudgetSoftDeleted({
    required this.budget,
    required this.actorUid,
  });

  final BudgetEntity budget;
  final String actorUid;

  @override
  List<Object?> get props => [budget, actorUid];
}

final class ExpenseCreateRequested extends BudgetsEvent {
  const ExpenseCreateRequested({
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
    required this.actorUid,
  });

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
  final String actorUid;

  @override
  List<Object?> get props => [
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
        actorUid,
      ];
}

final class ExpenseSoftDeleted extends BudgetsEvent {
  const ExpenseSoftDeleted({
    required this.expense,
    required this.actorUid,
  });

  final ExpenseEntity expense;
  final String actorUid;

  @override
  List<Object?> get props => [expense, actorUid];
}

final class SettlementRecordRequested extends BudgetsEvent {
  const SettlementRecordRequested({
    required this.payerUid,
    required this.payeeUid,
    required this.amount,
    required this.currency,
    this.note,
    required this.actorUid,
  });

  final String payerUid;
  final String payeeUid;
  final double amount;
  final String currency;
  final String? note;
  final String actorUid;

  @override
  List<Object?> get props => [
        payerUid,
        payeeUid,
        amount,
        currency,
        note,
        actorUid,
      ];
}

final class BudgetsFeedbackCleared extends BudgetsEvent {
  const BudgetsFeedbackCleared();
}

final class BudgetsCategoriesUpdated extends BudgetsEvent {
  const BudgetsCategoriesUpdated(this.categories);

  final List<WorkspaceCategoryEntity> categories;

  @override
  List<Object?> get props => [categories];
}

final class BudgetsListUpdated extends BudgetsEvent {
  const BudgetsListUpdated(this.budgets);

  final List<BudgetEntity> budgets;

  @override
  List<Object?> get props => [budgets];
}

final class BudgetsExpensesUpdated extends BudgetsEvent {
  const BudgetsExpensesUpdated(this.expenses);

  final List<ExpenseEntity> expenses;

  @override
  List<Object?> get props => [expenses];
}

final class BudgetsSettlementsUpdated extends BudgetsEvent {
  const BudgetsSettlementsUpdated(this.settlements);

  final List<SettlementEntity> settlements;

  @override
  List<Object?> get props => [settlements];
}

final class BudgetsStreamFailed extends BudgetsEvent {
  const BudgetsStreamFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
