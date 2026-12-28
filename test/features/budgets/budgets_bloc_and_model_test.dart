import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rideapp/features/budgets/data/models/budget_model.dart';
import 'package:rideapp/features/budgets/data/models/expense_model.dart';
import 'package:rideapp/features/budgets/data/models/settlement_model.dart';
import 'package:rideapp/features/budgets/domain/entities/budget_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/expense_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/settlement_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/simplified_debt.dart';
import 'package:rideapp/features/budgets/domain/entities/workspace_category_entity.dart';
import 'package:rideapp/features/budgets/domain/repositories/budgets_repository.dart';
import 'package:rideapp/features/budgets/domain/services/debt_simplifier.dart';
import 'package:rideapp/features/budgets/presentation/bloc/budgets_bloc.dart';
import 'package:rideapp/features/budgets/presentation/bloc/budgets_event.dart';
import 'package:rideapp/features/budgets/presentation/bloc/budgets_state.dart';

class MockBudgetsRepository extends Mock implements BudgetsRepository {}

void main() {
  group('BudgetStatus & Firestore Models', () {
    test('computes normal, warning (>=85%), and exceeded (>=100%) alert levels',
        () {
      const budget = BudgetEntity(
        id: 'b1',
        workspaceId: 'ws-1',
        categoryId: 'cat-fuel',
        monthlyCap: 200.0,
        currency: 'USD',
        alertThresholdPercentage: 0.85,
        period: '2026-12',
        createdBy: 'u1',
        updatedBy: 'u1',
      );

      final normal = BudgetStatus.compute(budget: budget, spentAmount: 100.0);
      expect(normal.alertLevel, BudgetAlertLevel.normal);
      expect(normal.ratio, 0.5);

      final warning = BudgetStatus.compute(budget: budget, spentAmount: 175.0);
      expect(warning.alertLevel, BudgetAlertLevel.warning);
      expect(warning.remainingAmount, 25.0);

      final exceeded = BudgetStatus.compute(budget: budget, spentAmount: 220.0);
      expect(exceeded.alertLevel, BudgetAlertLevel.exceeded);
      expect(exceeded.clampedProgress, 1.0);
    });

    test('models serialize strictly to Blueprint Section 3 / firestore.rules keys',
        () {
      final budgetMap = const BudgetModel(
        id: 'b1',
        workspaceId: 'ws-1',
        categoryId: 'cat-fuel',
        monthlyCap: 250.0,
        currency: 'usd',
        alertThresholdPercentage: 0.85,
        period: '2026-12',
        createdBy: 'u1',
        updatedBy: 'u1',
      ).toCreateFirestore();
      expect(budgetMap['currency'], 'USD');
      expect(budgetMap['alertThresholdPercentage'], 0.85);
      expect(budgetMap['version'], 1);
      expect(budgetMap['isDeleted'], false);

      final expenseMap = ExpenseModel(
        id: 'e1',
        workspaceId: 'ws-1',
        description: 'Alpine fuel stop',
        paidByUid: 'u1',
        originalAmount: 50000,
        originalCurrency: 'clp',
        exchangeRateAtEntry: 0.00105,
        baseCurrencyAmount: 52.50,
        splitType: SplitType.percentage,
        splits: const [
          ExpenseSplit(uid: 'u1', amount: 31.50, percentage: 60),
          ExpenseSplit(uid: 'u2', amount: 21.00, percentage: 40),
        ],
        categoryId: 'cat-fuel',
        expenseDate: DateTime(2026, 12, 15),
        createdBy: 'u1',
        updatedBy: 'u1',
      ).toCreateFirestore();
      expect(expenseMap['splitType'], 'PERCENTAGE');
      expect(expenseMap['originalCurrency'], 'CLP');
      expect((expenseMap['splits'] as List).length, 2);

      final settlementMap = SettlementModel(
        id: 's1',
        workspaceId: 'ws-1',
        payerUid: 'u2',
        payeeUid: 'u1',
        amount: 21.00,
        currency: 'usd',
        note: 'Bank transfer',
        settledAt: DateTime(2026, 12, 16),
        createdBy: 'u2',
        updatedBy: 'u2',
      ).toCreateFirestore();
      expect(settlementMap['payerUid'], 'u2');
      expect(settlementMap['payeeUid'], 'u1');
      expect(settlementMap['currency'], 'USD');
    });
  });

  group('BudgetsBloc', () {
    late MockBudgetsRepository repo;
    late StreamController<List<WorkspaceCategoryEntity>> catsCtrl;
    late StreamController<List<BudgetEntity>> budgetsCtrl;
    late StreamController<List<ExpenseEntity>> expensesCtrl;
    late StreamController<List<SettlementEntity>> settlementsCtrl;

    final expense = ExpenseEntity(
      id: 'e1',
      workspaceId: 'ws-1',
      description: 'Roadtrip fuel',
      paidByUid: 'u1',
      originalAmount: 100,
      originalCurrency: 'USD',
      exchangeRateAtEntry: 1.0,
      baseCurrencyAmount: 100,
      splitType: SplitType.equal,
      splits: const [
        ExpenseSplit(uid: 'u1', amount: 50),
        ExpenseSplit(uid: 'u2', amount: 50),
      ],
      categoryId: 'cat-fuel',
      expenseDate: DateTime(2026, 12, 10),
      createdBy: 'u1',
      updatedBy: 'u1',
    );

    const budget = BudgetEntity(
      id: 'b1',
      workspaceId: 'ws-1',
      categoryId: 'cat-fuel',
      monthlyCap: 110,
      currency: 'USD',
      alertThresholdPercentage: 0.85,
      period: '2026-12',
      createdBy: 'u1',
      updatedBy: 'u1',
    );

    final settlement = SettlementEntity(
      id: 's1',
      workspaceId: 'ws-1',
      payerUid: 'u2',
      payeeUid: 'u1',
      amount: 50,
      currency: 'USD',
      settledAt: DateTime(2026, 12, 11),
      createdBy: 'u2',
      updatedBy: 'u2',
    );

    setUpAll(() {
      registerFallbackValue(SplitType.equal);
      registerFallbackValue(DateTime(2026, 12, 10));
    });

    setUp(() {
      repo = MockBudgetsRepository();
      catsCtrl = StreamController<List<WorkspaceCategoryEntity>>.broadcast();
      budgetsCtrl = StreamController<List<BudgetEntity>>.broadcast();
      expensesCtrl = StreamController<List<ExpenseEntity>>.broadcast();
      settlementsCtrl = StreamController<List<SettlementEntity>>.broadcast();

      when(() => repo.watchCategories('ws-1')).thenAnswer((_) => catsCtrl.stream);
      when(() => repo.watchBudgets('ws-1')).thenAnswer((_) => budgetsCtrl.stream);
      when(() => repo.watchExpenses('ws-1')).thenAnswer((_) => expensesCtrl.stream);
      when(() => repo.watchSettlements('ws-1'))
          .thenAnswer((_) => settlementsCtrl.stream);
      when(
        () => repo.recordSettlement(
          workspaceId: any(named: 'workspaceId'),
          payerUid: any(named: 'payerUid'),
          payeeUid: any(named: 'payeeUid'),
          amount: any(named: 'amount'),
          currency: any(named: 'currency'),
          note: any(named: 'note'),
          actorUid: any(named: 'actorUid'),
        ),
      ).thenAnswer((_) async => settlement);
    });

    tearDown(() async {
      await catsCtrl.close();
      await budgetsCtrl.close();
      await expensesCtrl.close();
      await settlementsCtrl.close();
    });

    blocTest<BudgetsBloc, BudgetsState>(
      'subscribes to streams, triggers 85% budget alert, and simplifies debts',
      build: () => BudgetsBloc(
        budgetsRepository: repo,
        debtRunner: (req) async => simplifyWorkspaceDebts(req),
        initialPeriod: '2026-12',
      ),
      act: (bloc) async {
        bloc.add(const BudgetsWorkspaceSubscribed('ws-1'));
        await Future<void>.delayed(Duration.zero);
        budgetsCtrl.add([budget]);
        expensesCtrl.add([expense]);
        await Future<void>.delayed(Duration.zero);
        settlementsCtrl.add([settlement]);
      },
      verify: (bloc) {
        final state = bloc.state;
        expect(state.status, BudgetsLoadStatus.loaded);
        expect(state.budgetStatuses.single.alertLevel, BudgetAlertLevel.warning);
        expect(state.simplifiedDebts, isEmpty);
      },
    );

    blocTest<BudgetsBloc, BudgetsState>(
      'computes simplified debt before settlement and records settlement',
      build: () => BudgetsBloc(
        budgetsRepository: repo,
        debtRunner: (req) async => simplifyWorkspaceDebts(req),
        initialPeriod: '2026-12',
      ),
      act: (bloc) async {
        bloc.add(const BudgetsWorkspaceSubscribed('ws-1'));
        await Future<void>.delayed(Duration.zero);
        expensesCtrl.add([expense]);
        await Future<void>.delayed(Duration.zero);
        expect(
          bloc.state.simplifiedDebts,
          const [SimplifiedDebt(fromUid: 'u2', toUid: 'u1', amount: 50.0)],
        );
        bloc.add(
          const SettlementRecordRequested(
            payerUid: 'u2',
            payeeUid: 'u1',
            amount: 50,
            currency: 'USD',
            note: 'Paid cash',
            actorUid: 'u2',
          ),
        );
      },
      verify: (bloc) {
        expect(bloc.state.successMessage, 'settlement_recorded');
        verify(
          () => repo.recordSettlement(
            workspaceId: 'ws-1',
            payerUid: 'u2',
            payeeUid: 'u1',
            amount: 50,
            currency: 'USD',
            note: 'Paid cash',
            actorUid: 'u2',
          ),
        ).called(1);
      },
    );
  });
}
