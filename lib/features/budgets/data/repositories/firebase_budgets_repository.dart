import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/budgets/data/models/budget_model.dart';
import 'package:rideapp/features/budgets/data/models/expense_model.dart';
import 'package:rideapp/features/budgets/data/models/settlement_model.dart';
import 'package:rideapp/features/budgets/data/models/workspace_category_model.dart';
import 'package:rideapp/features/budgets/domain/entities/budget_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/expense_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/settlement_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/workspace_category_entity.dart';
import 'package:rideapp/features/budgets/domain/repositories/budgets_repository.dart';

class FirebaseBudgetsRepository implements BudgetsRepository {
  FirebaseBudgetsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _wsDoc(String workspaceId) =>
      _firestore.collection('workspaces').doc(workspaceId);

  @override
  Stream<List<WorkspaceCategoryEntity>> watchCategories(String workspaceId) {
    return _wsDoc(workspaceId)
        .collection('categories')
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .where((doc) => (doc.data()['isDeleted'] as bool?) != true)
          .map(
            (doc) => WorkspaceCategoryModel.fromFirestore(
              doc,
              workspaceId: workspaceId,
            ),
          )
          .toList();
      list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return list;
    });
  }

  @override
  Stream<List<BudgetEntity>> watchBudgets(String workspaceId) {
    return _wsDoc(workspaceId)
        .collection('budgets')
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map(
            (doc) => BudgetModel.fromFirestore(
              doc,
              workspaceId: workspaceId,
            ),
          )
          .where((b) => !b.isDeleted)
          .toList();
      list.sort((a, b) {
        // Put global workspace cap first, then sort alphabetically by categoryId.
        if (a.categoryId == null && b.categoryId != null) return -1;
        if (b.categoryId == null && a.categoryId != null) return 1;
        return (a.categoryId ?? '').compareTo(b.categoryId ?? '');
      });
      return list;
    });
  }

  @override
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
  }) async {
    if (monthlyCap <= 0 || !monthlyCap.isFinite) {
      throw const ValidationFailure('Monthly budget cap must be positive.');
    }
    final clampedThreshold = alertThresholdPercentage.clamp(0.1, 1.0);
    final normalizedCategory =
        (categoryId != null && categoryId.trim().isNotEmpty)
            ? categoryId.trim()
            : null;
    final budgetsRef = _wsDoc(workspaceId).collection('budgets');
    final now = DateTime.now();

    if (existingBudgetId != null && existingBudgetId.isNotEmpty) {
      final nextVersion = existingVersion + 1;
      await budgetsRef.doc(existingBudgetId).update(
            BudgetModel.toUpdateFirestore(
              categoryId: normalizedCategory,
              monthlyCap: monthlyCap,
              currency: currency,
              alertThresholdPercentage: clampedThreshold,
              period: period,
              actorUid: actorUid,
              nextVersion: nextVersion,
            ),
          );
      return BudgetModel(
        id: existingBudgetId,
        workspaceId: workspaceId,
        categoryId: normalizedCategory,
        monthlyCap: monthlyCap,
        currency: currency.toUpperCase(),
        alertThresholdPercentage: clampedThreshold,
        period: period,
        createdBy: actorUid,
        updatedBy: actorUid,
        updatedAt: now,
        version: nextVersion,
      );
    }

    final docRef = budgetsRef.doc();
    final model = BudgetModel(
      id: docRef.id,
      workspaceId: workspaceId,
      categoryId: normalizedCategory,
      monthlyCap: monthlyCap,
      currency: currency.toUpperCase(),
      alertThresholdPercentage: clampedThreshold,
      period: period,
      createdBy: actorUid,
      createdAt: now,
      updatedBy: actorUid,
      updatedAt: now,
      version: 1,
    );
    await docRef.set(model.toCreateFirestore());
    return model;
  }

  @override
  Future<void> softDeleteBudget({
    required BudgetEntity budget,
    required String actorUid,
  }) async {
    await _wsDoc(budget.workspaceId)
        .collection('budgets')
        .doc(budget.id)
        .update(
          BudgetModel.toSoftDeleteFirestore(
            budget: budget,
            actorUid: actorUid,
          ),
        );
  }

  @override
  Stream<List<ExpenseEntity>> watchExpenses(String workspaceId) {
    return _wsDoc(workspaceId)
        .collection('expenses')
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map(
            (doc) => ExpenseModel.fromFirestore(
              doc,
              workspaceId: workspaceId,
            ),
          )
          .where((e) => !e.isDeleted)
          .toList();
      list.sort((a, b) => b.expenseDate.compareTo(a.expenseDate));
      return list;
    });
  }

  @override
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
  }) async {
    final trimmedDesc = description.trim();
    if (trimmedDesc.isEmpty) {
      throw const ValidationFailure('Expense description cannot be empty.');
    }
    if (splits.isEmpty) {
      throw const ValidationFailure('Expense must include at least one split.');
    }

    final docRef = _wsDoc(workspaceId).collection('expenses').doc();
    final now = DateTime.now();
    final model = ExpenseModel(
      id: docRef.id,
      workspaceId: workspaceId,
      description: trimmedDesc,
      paidByUid: paidByUid,
      originalAmount: originalAmount,
      originalCurrency: originalCurrency.toUpperCase(),
      exchangeRateAtEntry: exchangeRateAtEntry,
      baseCurrencyAmount: baseCurrencyAmount,
      splitType: splitType,
      splits: splits,
      categoryId: categoryId.trim().isEmpty ? 'general' : categoryId.trim(),
      receiptUrl: (receiptUrl != null && receiptUrl.trim().isNotEmpty)
          ? receiptUrl.trim()
          : null,
      expenseDate: expenseDate,
      createdBy: actorUid,
      createdAt: now,
      updatedBy: actorUid,
      updatedAt: now,
      version: 1,
    );

    await docRef.set(model.toCreateFirestore());
    return model;
  }

  @override
  Future<void> softDeleteExpense({
    required ExpenseEntity expense,
    required String actorUid,
  }) async {
    await _wsDoc(expense.workspaceId)
        .collection('expenses')
        .doc(expense.id)
        .update(
          ExpenseModel.toSoftDeleteFirestore(
            expense: expense,
            actorUid: actorUid,
          ),
        );
  }

  @override
  Stream<List<SettlementEntity>> watchSettlements(String workspaceId) {
    return _wsDoc(workspaceId)
        .collection('settlements')
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map(
            (doc) => SettlementModel.fromFirestore(
              doc,
              workspaceId: workspaceId,
            ),
          )
          .where((s) => !s.isDeleted)
          .toList();
      list.sort((a, b) => b.settledAt.compareTo(a.settledAt));
      return list;
    });
  }

  @override
  Future<SettlementEntity> recordSettlement({
    required String workspaceId,
    required String payerUid,
    required String payeeUid,
    required double amount,
    required String currency,
    String? note,
    required String actorUid,
  }) async {
    if (payerUid.isEmpty || payeeUid.isEmpty || payerUid == payeeUid) {
      throw const ValidationFailure(
        'Payer and payee must be two different workspace members.',
      );
    }
    if (!amount.isFinite || amount <= 0) {
      throw const ValidationFailure(
        'Settlement amount must be greater than zero.',
      );
    }

    final docRef = _wsDoc(workspaceId).collection('settlements').doc();
    final now = DateTime.now();
    final roundedAmount = (amount * 100).round() / 100;
    final model = SettlementModel(
      id: docRef.id,
      workspaceId: workspaceId,
      payerUid: payerUid,
      payeeUid: payeeUid,
      amount: roundedAmount,
      currency: currency.toUpperCase(),
      note: note?.trim(),
      settledAt: now,
      createdBy: actorUid,
      createdAt: now,
      updatedBy: actorUid,
      updatedAt: now,
      version: 1,
    );

    await docRef.set(model.toCreateFirestore());
    return model;
  }
}
