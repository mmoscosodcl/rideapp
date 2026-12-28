import 'package:rideapp/features/budgets/domain/entities/budget_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/expense_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/settlement_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/workspace_category_entity.dart';

/// Domain contract for workspace categories, monthly budgets, shared expenses,
/// and append-only peer-to-peer settlements.
abstract class BudgetsRepository {
  Stream<List<WorkspaceCategoryEntity>> watchCategories(String workspaceId);

  Stream<List<BudgetEntity>> watchBudgets(String workspaceId);

  Future<BudgetEntity> upsertBudget({
    required String workspaceId,
    String? existingBudgetId,
    int existingVersion = 0,
    String? categoryId,
    required double monthlyCap,
    required String currency,
    required double alertThresholdPercentage,
    required String period,
    required String actorUid,
  });

  Future<void> softDeleteBudget({
    required BudgetEntity budget,
    required String actorUid,
  });

  Stream<List<ExpenseEntity>> watchExpenses(String workspaceId);

  Future<ExpenseEntity> createExpense({
    required String workspaceId,
    required String description,
    required String paidByUid,
    required double originalAmount,
    required String originalCurrency,
    required double exchangeRateAtEntry,
    required double baseCurrencyAmount,
    required SplitType splitType,
    required List<ExpenseSplit> splits,
    required String categoryId,
    String? receiptUrl,
    required DateTime expenseDate,
    required String actorUid,
  });

  Future<void> softDeleteExpense({
    required ExpenseEntity expense,
    required String actorUid,
  });

  Stream<List<SettlementEntity>> watchSettlements(String workspaceId);

  Future<SettlementEntity> recordSettlement({
    required String workspaceId,
    required String payerUid,
    required String payeeUid,
    required double amount,
    required String currency,
    String? note,
    required String actorUid,
  });
}
