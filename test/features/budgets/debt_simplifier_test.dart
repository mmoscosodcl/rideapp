import 'package:flutter_test/flutter_test.dart';
import 'package:rideapp/features/budgets/domain/entities/expense_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/settlement_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/simplified_debt.dart';
import 'package:rideapp/features/budgets/domain/services/debt_simplifier.dart';

void main() {
  ExpenseEntity makeExpense({
    required String id,
    required String paidBy,
    required double baseAmount,
    required List<ExpenseSplit> splits,
    bool isDeleted = false,
  }) {
    return ExpenseEntity(
      id: id,
      workspaceId: 'ws-1',
      description: 'Test $id',
      paidByUid: paidBy,
      originalAmount: baseAmount,
      originalCurrency: 'USD',
      exchangeRateAtEntry: 1.0,
      baseCurrencyAmount: baseAmount,
      splitType: SplitType.equal,
      splits: splits,
      categoryId: 'cat-1',
      expenseDate: DateTime(2026, 12, 10),
      createdBy: paidBy,
      updatedBy: paidBy,
      isDeleted: isDeleted,
    );
  }

  SettlementEntity makeSettlement({
    required String id,
    required String payer,
    required String payee,
    required double amount,
  }) {
    return SettlementEntity(
      id: id,
      workspaceId: 'ws-1',
      payerUid: payer,
      payeeUid: payee,
      amount: amount,
      currency: 'USD',
      settledAt: DateTime(2026, 12, 12),
      createdBy: payer,
      updatedBy: payer,
    );
  }

  group('DebtSimplifier', () {
    test('reduces 3-member cycle to minimum transfers', () {
      // Alice pays $60 split equally among A, B, C -> A:+40, B:-20, C:-20
      // Bob pays $30 split equally among A, B, C -> A:-10, B:+20, C:-10
      // Net: A:+30, B:0, C:-30 -> single transfer C -> A for $30.00!
      final expenses = [
        makeExpense(
          id: 'e1',
          paidBy: 'alice',
          baseAmount: 60,
          splits: const [
            ExpenseSplit(uid: 'alice', amount: 20),
            ExpenseSplit(uid: 'bob', amount: 20),
            ExpenseSplit(uid: 'carol', amount: 20),
          ],
        ),
        makeExpense(
          id: 'e2',
          paidBy: 'bob',
          baseAmount: 30,
          splits: const [
            ExpenseSplit(uid: 'alice', amount: 10),
            ExpenseSplit(uid: 'bob', amount: 10),
            ExpenseSplit(uid: 'carol', amount: 10),
          ],
        ),
      ];

      final result = simplifyWorkspaceDebts(
        DebtSimplificationRequest(expenses: expenses, settlements: const []),
      );

      expect(result.netBalances['alice'], 30.0);
      expect(result.netBalances['bob'], 0.0);
      expect(result.netBalances['carol'], -30.0);
      expect(result.simplifiedDebts, const [
        SimplifiedDebt(fromUid: 'carol', toUid: 'alice', amount: 30.0),
      ]);
    });

    test('applies partial and full settlements and eliminates zero balances', () {
      final expenses = [
        makeExpense(
          id: 'e1',
          paidBy: 'manuel',
          baseAmount: 100,
          splits: const [
            ExpenseSplit(uid: 'manuel', amount: 60),
            ExpenseSplit(uid: 'camila', amount: 40),
          ],
        ),
      ];

      // Partial settlement of $15
      final partial = simplifyWorkspaceDebts(
        DebtSimplificationRequest(
          expenses: expenses,
          settlements: [
            makeSettlement(
              id: 's1',
              payer: 'camila',
              payee: 'manuel',
              amount: 15,
            ),
          ],
        ),
      );
      expect(partial.simplifiedDebts, const [
        SimplifiedDebt(fromUid: 'camila', toUid: 'manuel', amount: 25.0),
      ]);

      // Full settlement remaining $25
      final settled = simplifyWorkspaceDebts(
        DebtSimplificationRequest(
          expenses: expenses,
          settlements: [
            makeSettlement(
              id: 's1',
              payer: 'camila',
              payee: 'manuel',
              amount: 15,
            ),
            makeSettlement(
              id: 's2',
              payer: 'camila',
              payee: 'manuel',
              amount: 25,
            ),
          ],
        ),
      );
      expect(settled.simplifiedDebts, isEmpty);
      expect(settled.netBalances['manuel'], 0.0);
      expect(settled.netBalances['camila'], 0.0);
    });

    test('ignores soft-deleted expenses', () {
      final result = simplifyWorkspaceDebts(
        DebtSimplificationRequest(
          expenses: [
            makeExpense(
              id: 'e-del',
              paidBy: 'manuel',
              baseAmount: 80,
              splits: const [
                ExpenseSplit(uid: 'manuel', amount: 40),
                ExpenseSplit(uid: 'camila', amount: 40),
              ],
              isDeleted: true,
            ),
          ],
          settlements: const [],
        ),
      );
      expect(result.simplifiedDebts, isEmpty);
      expect(result.netBalances, isEmpty);
    });
  });
}
