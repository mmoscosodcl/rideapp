import 'package:equatable/equatable.dart';
import 'package:rideapp/features/budgets/domain/entities/budget_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/expense_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/settlement_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/simplified_debt.dart';
import 'package:rideapp/features/budgets/domain/entities/workspace_category_entity.dart';

enum BudgetsLoadStatus { initial, loading, loaded, failure }

class BudgetsState extends Equatable {
  BudgetsState({
    this.status = BudgetsLoadStatus.initial,
    this.workspaceId,
    String? selectedPeriod,
    this.categories = const <WorkspaceCategoryEntity>[],
    this.budgets = const <BudgetEntity>[],
    this.expenses = const <ExpenseEntity>[],
    this.settlements = const <SettlementEntity>[],
    this.netBalances = const <String, double>{},
    this.simplifiedDebts = const <SimplifiedDebt>[],
    this.isSubmitting = false,
    this.errorMessage,
    this.successMessage,
  }) : selectedPeriod =
            selectedPeriod ?? BudgetEntity.formatPeriod(DateTime.now());

  final BudgetsLoadStatus status;
  final String? workspaceId;
  final String selectedPeriod;
  final List<WorkspaceCategoryEntity> categories;
  final List<BudgetEntity> budgets;
  final List<ExpenseEntity> expenses;
  final List<SettlementEntity> settlements;
  final Map<String, double> netBalances;
  final List<SimplifiedDebt> simplifiedDebts;
  final bool isSubmitting;
  final String? errorMessage;
  final String? successMessage;

  List<WorkspaceCategoryEntity> get expenseCategories {
    final filtered =
        categories.where((c) => c.type == 'expense' || c.type == 'general').toList();
    return filtered.isNotEmpty ? filtered : categories;
  }

  List<ExpenseEntity> get periodExpenses => expenses
      .where((e) => !e.isDeleted && e.period == selectedPeriod)
      .toList(growable: false);

  List<BudgetEntity> get periodBudgets => budgets
      .where((b) => !b.isDeleted && b.period == selectedPeriod)
      .toList(growable: false);

  double get totalPeriodSpend {
    var total = 0.0;
    for (final expense in periodExpenses) {
      total += expense.baseCurrencyAmount;
    }
    return (total * 100).round() / 100;
  }

  List<BudgetStatus> get budgetStatuses {
    final activeExpenses = periodExpenses;
    return periodBudgets.map((budget) {
      var spent = 0.0;
      for (final expense in activeExpenses) {
        if (budget.categoryId == null ||
            expense.categoryId == budget.categoryId) {
          spent += expense.baseCurrencyAmount;
        }
      }
      return BudgetStatus.compute(budget: budget, spentAmount: spent);
    }).toList(growable: false);
  }

  WorkspaceCategoryEntity? categoryById(String? categoryId) {
    if (categoryId == null) return null;
    for (final cat in categories) {
      if (cat.id == categoryId) return cat;
    }
    return null;
  }

  BudgetsState copyWith({
    BudgetsLoadStatus? status,
    String? workspaceId,
    bool clearWorkspaceId = false,
    String? selectedPeriod,
    List<WorkspaceCategoryEntity>? categories,
    List<BudgetEntity>? budgets,
    List<ExpenseEntity>? expenses,
    List<SettlementEntity>? settlements,
    Map<String, double>? netBalances,
    List<SimplifiedDebt>? simplifiedDebts,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return BudgetsState(
      status: status ?? this.status,
      workspaceId: clearWorkspaceId ? null : (workspaceId ?? this.workspaceId),
      selectedPeriod: selectedPeriod ?? this.selectedPeriod,
      categories: categories ?? this.categories,
      budgets: budgets ?? this.budgets,
      expenses: expenses ?? this.expenses,
      settlements: settlements ?? this.settlements,
      netBalances: netBalances ?? this.netBalances,
      simplifiedDebts: simplifiedDebts ?? this.simplifiedDebts,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        workspaceId,
        selectedPeriod,
        categories,
        budgets,
        expenses,
        settlements,
        netBalances,
        simplifiedDebts,
        isSubmitting,
        errorMessage,
        successMessage,
      ];
}
