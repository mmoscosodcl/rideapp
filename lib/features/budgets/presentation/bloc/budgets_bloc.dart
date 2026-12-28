import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/budgets/domain/entities/budget_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/expense_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/settlement_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/workspace_category_entity.dart';
import 'package:rideapp/features/budgets/domain/repositories/budgets_repository.dart';
import 'package:rideapp/features/budgets/domain/services/debt_simplifier.dart';
import 'package:rideapp/features/budgets/presentation/bloc/budgets_event.dart';
import 'package:rideapp/features/budgets/presentation/bloc/budgets_state.dart';

typedef DebtSimplifierRunner = Future<DebtSimplificationResult> Function(
  DebtSimplificationRequest request,
);

Future<DebtSimplificationResult> _defaultDebtRunner(
  DebtSimplificationRequest request,
) {
  return compute(simplifyWorkspaceDebts, request);
}

class BudgetsBloc extends Bloc<BudgetsEvent, BudgetsState> {
  BudgetsBloc({
    required BudgetsRepository budgetsRepository,
    DebtSimplifierRunner? debtRunner,
    String? initialPeriod,
  })  : _repository = budgetsRepository,
        _debtRunner = debtRunner ?? _defaultDebtRunner,
        super(BudgetsState(selectedPeriod: initialPeriod)) {
    on<BudgetsWorkspaceSubscribed>(_onWorkspaceSubscribed);
    on<BudgetsCleared>(_onCleared);
    on<BudgetsPeriodChanged>(_onPeriodChanged);
    on<BudgetsCategoriesUpdated>(_onCategoriesUpdated);
    on<BudgetsListUpdated>(_onBudgetsUpdated);
    on<BudgetsExpensesUpdated>(_onExpensesUpdated);
    on<BudgetsSettlementsUpdated>(_onSettlementsUpdated);
    on<BudgetsStreamFailed>(_onStreamFailed);
    on<BudgetUpsertRequested>(_onBudgetUpsertRequested);
    on<BudgetSoftDeleted>(_onBudgetSoftDeleted);
    on<ExpenseCreateRequested>(_onExpenseCreateRequested);
    on<ExpenseSoftDeleted>(_onExpenseSoftDeleted);
    on<SettlementRecordRequested>(_onSettlementRecordRequested);
    on<BudgetsFeedbackCleared>(_onFeedbackCleared);
  }

  final BudgetsRepository _repository;
  final DebtSimplifierRunner _debtRunner;

  StreamSubscription<List<WorkspaceCategoryEntity>>? _categoriesSub;
  StreamSubscription<List<BudgetEntity>>? _budgetsSub;
  StreamSubscription<List<ExpenseEntity>>? _expensesSub;
  StreamSubscription<List<SettlementEntity>>? _settlementsSub;

  Future<void> _cancelSubscriptions() async {
    await _categoriesSub?.cancel();
    await _budgetsSub?.cancel();
    await _expensesSub?.cancel();
    await _settlementsSub?.cancel();
    _categoriesSub = null;
    _budgetsSub = null;
    _expensesSub = null;
    _settlementsSub = null;
  }

  Future<void> _onWorkspaceSubscribed(
    BudgetsWorkspaceSubscribed event,
    Emitter<BudgetsState> emit,
  ) async {
    await _cancelSubscriptions();
    emit(
      state.copyWith(
        status: BudgetsLoadStatus.loading,
        workspaceId: event.workspaceId,
        categories: const <WorkspaceCategoryEntity>[],
        budgets: const <BudgetEntity>[],
        expenses: const <ExpenseEntity>[],
        settlements: const <SettlementEntity>[],
        netBalances: const <String, double>{},
        simplifiedDebts: const [],
        clearError: true,
        clearSuccess: true,
      ),
    );

    _categoriesSub = _repository.watchCategories(event.workspaceId).listen(
          (items) => add(BudgetsCategoriesUpdated(items)),
          onError: (Object err) => add(BudgetsStreamFailed(err.toString())),
        );
    _budgetsSub = _repository.watchBudgets(event.workspaceId).listen(
          (items) => add(BudgetsListUpdated(items)),
          onError: (Object err) => add(BudgetsStreamFailed(err.toString())),
        );
    _expensesSub = _repository.watchExpenses(event.workspaceId).listen(
          (items) => add(BudgetsExpensesUpdated(items)),
          onError: (Object err) => add(BudgetsStreamFailed(err.toString())),
        );
    _settlementsSub = _repository.watchSettlements(event.workspaceId).listen(
          (items) => add(BudgetsSettlementsUpdated(items)),
          onError: (Object err) => add(BudgetsStreamFailed(err.toString())),
        );
  }

  Future<void> _onCleared(
    BudgetsCleared event,
    Emitter<BudgetsState> emit,
  ) async {
    await _cancelSubscriptions();
    emit(BudgetsState(selectedPeriod: state.selectedPeriod));
  }

  void _onPeriodChanged(
    BudgetsPeriodChanged event,
    Emitter<BudgetsState> emit,
  ) {
    emit(
      state.copyWith(
        selectedPeriod: event.period,
        clearError: true,
        clearSuccess: true,
      ),
    );
  }

  void _onCategoriesUpdated(
    BudgetsCategoriesUpdated event,
    Emitter<BudgetsState> emit,
  ) {
    emit(
      state.copyWith(
        status: BudgetsLoadStatus.loaded,
        categories: event.categories,
        clearError: true,
      ),
    );
  }

  void _onBudgetsUpdated(
    BudgetsListUpdated event,
    Emitter<BudgetsState> emit,
  ) {
    emit(
      state.copyWith(
        status: BudgetsLoadStatus.loaded,
        budgets: event.budgets,
        clearError: true,
      ),
    );
  }

  Future<void> _onExpensesUpdated(
    BudgetsExpensesUpdated event,
    Emitter<BudgetsState> emit,
  ) async {
    final result = await _debtRunner(
      DebtSimplificationRequest(
        expenses: event.expenses,
        settlements: state.settlements,
      ),
    );
    emit(
      state.copyWith(
        status: BudgetsLoadStatus.loaded,
        expenses: event.expenses,
        netBalances: result.netBalances,
        simplifiedDebts: result.simplifiedDebts,
        clearError: true,
      ),
    );
  }

  Future<void> _onSettlementsUpdated(
    BudgetsSettlementsUpdated event,
    Emitter<BudgetsState> emit,
  ) async {
    final result = await _debtRunner(
      DebtSimplificationRequest(
        expenses: state.expenses,
        settlements: event.settlements,
      ),
    );
    emit(
      state.copyWith(
        status: BudgetsLoadStatus.loaded,
        settlements: event.settlements,
        netBalances: result.netBalances,
        simplifiedDebts: result.simplifiedDebts,
        clearError: true,
      ),
    );
  }

  void _onStreamFailed(
    BudgetsStreamFailed event,
    Emitter<BudgetsState> emit,
  ) {
    emit(
      state.copyWith(
        status: BudgetsLoadStatus.failure,
        errorMessage: event.message,
      ),
    );
  }

  Future<void> _onBudgetUpsertRequested(
    BudgetUpsertRequested event,
    Emitter<BudgetsState> emit,
  ) async {
    final wsId = state.workspaceId;
    if (wsId == null) return;
    emit(
      state.copyWith(isSubmitting: true, clearError: true, clearSuccess: true),
    );
    try {
      await _repository.upsertBudget(
        workspaceId: wsId,
        existingBudgetId: event.existingBudgetId,
        existingVersion: event.existingVersion,
        categoryId: event.categoryId,
        monthlyCap: event.monthlyCap,
        currency: event.currency,
        alertThresholdPercentage: event.alertThresholdPercentage,
        period: event.period,
        actorUid: event.actorUid,
      );
      emit(
        state.copyWith(
          isSubmitting: false,
          successMessage: 'budget_saved',
        ),
      );
    } on Failure catch (f) {
      emit(state.copyWith(isSubmitting: false, errorMessage: f.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onBudgetSoftDeleted(
    BudgetSoftDeleted event,
    Emitter<BudgetsState> emit,
  ) async {
    emit(
      state.copyWith(isSubmitting: true, clearError: true, clearSuccess: true),
    );
    try {
      await _repository.softDeleteBudget(
        budget: event.budget,
        actorUid: event.actorUid,
      );
      emit(state.copyWith(isSubmitting: false));
    } on Failure catch (f) {
      emit(state.copyWith(isSubmitting: false, errorMessage: f.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onExpenseCreateRequested(
    ExpenseCreateRequested event,
    Emitter<BudgetsState> emit,
  ) async {
    final wsId = state.workspaceId;
    if (wsId == null) return;
    emit(
      state.copyWith(isSubmitting: true, clearError: true, clearSuccess: true),
    );
    try {
      await _repository.createExpense(
        workspaceId: wsId,
        description: event.description,
        paidByUid: event.paidByUid,
        originalAmount: event.originalAmount,
        originalCurrency: event.originalCurrency,
        exchangeRateAtEntry: event.exchangeRateAtEntry,
        baseCurrencyAmount: event.baseCurrencyAmount,
        splitType: event.splitType,
        splits: event.splits,
        categoryId: event.categoryId,
        receiptUrl: event.receiptUrl,
        expenseDate: event.expenseDate,
        actorUid: event.actorUid,
      );
      emit(
        state.copyWith(
          isSubmitting: false,
          successMessage: 'expense_saved',
        ),
      );
    } on Failure catch (f) {
      emit(state.copyWith(isSubmitting: false, errorMessage: f.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onExpenseSoftDeleted(
    ExpenseSoftDeleted event,
    Emitter<BudgetsState> emit,
  ) async {
    emit(
      state.copyWith(isSubmitting: true, clearError: true, clearSuccess: true),
    );
    try {
      await _repository.softDeleteExpense(
        expense: event.expense,
        actorUid: event.actorUid,
      );
      emit(state.copyWith(isSubmitting: false));
    } on Failure catch (f) {
      emit(state.copyWith(isSubmitting: false, errorMessage: f.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onSettlementRecordRequested(
    SettlementRecordRequested event,
    Emitter<BudgetsState> emit,
  ) async {
    final wsId = state.workspaceId;
    if (wsId == null) return;
    emit(
      state.copyWith(isSubmitting: true, clearError: true, clearSuccess: true),
    );
    try {
      await _repository.recordSettlement(
        workspaceId: wsId,
        payerUid: event.payerUid,
        payeeUid: event.payeeUid,
        amount: event.amount,
        currency: event.currency,
        note: event.note,
        actorUid: event.actorUid,
      );
      emit(
        state.copyWith(
          isSubmitting: false,
          successMessage: 'settlement_recorded',
        ),
      );
    } on Failure catch (f) {
      emit(state.copyWith(isSubmitting: false, errorMessage: f.message));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.toString()));
    }
  }

  void _onFeedbackCleared(
    BudgetsFeedbackCleared event,
    Emitter<BudgetsState> emit,
  ) {
    emit(state.copyWith(clearError: true, clearSuccess: true));
  }

  @override
  Future<void> close() async {
    await _cancelSubscriptions();
    return super.close();
  }
}
