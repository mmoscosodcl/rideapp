import 'dart:math' as math;

import 'package:rideapp/features/budgets/domain/entities/expense_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/settlement_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/simplified_debt.dart';

/// Immutable payload passed into [simplifyWorkspaceDebts] (supports `compute()`).
class DebtSimplificationRequest {
  const DebtSimplificationRequest({
    required this.expenses,
    required this.settlements,
  });

  final List<ExpenseEntity> expenses;
  final List<SettlementEntity> settlements;
}

/// Result of computing workspace member balances & simplified settlement transfers.
class DebtSimplificationResult {
  const DebtSimplificationResult({
    required this.netBalances,
    required this.simplifiedDebts,
  });

  /// Positive = member is owed money (creditor); negative = member owes money (debtor).
  final Map<String, double> netBalances;

  /// Minimal set of peer-to-peer transfers to zero out every member balance.
  final List<SimplifiedDebt> simplifiedDebts;
}

/// Top-level isolate-safe entry point suitable for Flutter's `compute()`.
DebtSimplificationResult simplifyWorkspaceDebts(
  DebtSimplificationRequest request,
) {
  final netBalances = DebtSimplifier.computeNetBalances(
    expenses: request.expenses,
    settlements: request.settlements,
  );
  final debts = DebtSimplifier.simplifyBalances(netBalances);
  return DebtSimplificationResult(
    netBalances: netBalances,
    simplifiedDebts: debts,
  );
}

/// Pure bipartite greedy debt simplification engine (Blueprint Section 2.D).
class DebtSimplifier {
  const DebtSimplifier._();

  /// Computes net balances per UID in workspace base currency.
  ///
  /// - Paying an expense credits [ExpenseEntity.paidByUid] by `baseCurrencyAmount`.
  /// - Each [ExpenseSplit] debits `split.uid` by `split.amount`.
  /// - Recording a [SettlementEntity] credits `payerUid` (reduces their debt)
  ///   and debits `payeeUid` (reduces what they are owed).
  static Map<String, double> computeNetBalances({
    required List<ExpenseEntity> expenses,
    required List<SettlementEntity> settlements,
  }) {
    final balanceCents = <String, int>{};

    void addCents(String uid, int delta) {
      if (uid.isEmpty || delta == 0) return;
      balanceCents[uid] = (balanceCents[uid] ?? 0) + delta;
    }

    for (final expense in expenses) {
      if (expense.isDeleted) continue;
      addCents(expense.paidByUid, (expense.baseCurrencyAmount * 100).round());
      for (final split in expense.splits) {
        addCents(split.uid, -(split.amount * 100).round());
      }
    }

    for (final settlement in settlements) {
      if (settlement.isDeleted) continue;
      final cents = (settlement.amount * 100).round();
      addCents(settlement.payerUid, cents);
      addCents(settlement.payeeUid, -cents);
    }

    final result = <String, double>{};
    for (final entry in balanceCents.entries) {
      // Eliminate sub-cent floating dust.
      if (entry.value.abs() > 0) {
        result[entry.key] = entry.value / 100.0;
      } else {
        result[entry.key] = 0.0;
      }
    }
    return result;
  }

  /// Runs bipartite greedy matching between debtors (negative balance) and
  /// creditors (positive balance) to produce minimal settlement transfers.
  static List<SimplifiedDebt> simplifyBalances(
    Map<String, double> netBalances,
  ) {
    final debtors = <_BalanceNode>[];
    final creditors = <_BalanceNode>[];

    for (final entry in netBalances.entries) {
      final cents = (entry.value * 100).round();
      if (cents < 0) {
        debtors.add(_BalanceNode(uid: entry.key, cents: -cents));
      } else if (cents > 0) {
        creditors.add(_BalanceNode(uid: entry.key, cents: cents));
      }
    }

    // Largest amounts first for deterministic greedy matching with UID tie-breaker.
    int compareNodes(_BalanceNode a, _BalanceNode b) {
      final diff = b.cents.compareTo(a.cents);
      return diff != 0 ? diff : a.uid.compareTo(b.uid);
    }

    debtors.sort(compareNodes);
    creditors.sort(compareNodes);

    final transfers = <SimplifiedDebt>[];
    var i = 0;
    var j = 0;

    while (i < debtors.length && j < creditors.length) {
      final debtor = debtors[i];
      final creditor = creditors[j];
      final settledCents = math.min(debtor.cents, creditor.cents);

      if (settledCents > 0) {
        transfers.add(
          SimplifiedDebt(
            fromUid: debtor.uid,
            toUid: creditor.uid,
            amount: settledCents / 100.0,
          ),
        );
      }

      debtor.cents -= settledCents;
      creditor.cents -= settledCents;

      if (debtor.cents == 0) i++;
      if (creditor.cents == 0) j++;
    }

    return transfers;
  }
}

class _BalanceNode {
  _BalanceNode({required this.uid, required this.cents});

  final String uid;
  int cents;
}
