import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rideapp/core/constants/app_constants.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/budgets/domain/entities/budget_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/expense_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/settlement_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/simplified_debt.dart';
import 'package:rideapp/features/budgets/domain/services/currency_converter.dart';
import 'package:rideapp/features/budgets/presentation/bloc/budgets_bloc.dart';
import 'package:rideapp/features/budgets/presentation/bloc/budgets_event.dart';
import 'package:rideapp/features/budgets/presentation/bloc/budgets_state.dart';
import 'package:rideapp/features/budgets/presentation/widgets/set_budget_dialog.dart';
import 'package:rideapp/features/budgets/presentation/widgets/settle_up_sheet.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_member_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_bloc.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_state.dart';

class BudgetsLedgerScreen extends StatelessWidget {
  const BudgetsLedgerScreen({super.key});

  String _memberName(
    String uid,
    List<WorkspaceMemberEntity> members,
    String? currentUid,
  ) {
    for (final m in members) {
      if (m.uid == uid) return m.displayName;
    }
    if (uid == currentUid) return 'Me';
    return uid.length > 8 ? '${uid.substring(0, 8)}…' : uid;
  }

  String _shiftPeriod(String period, int monthDelta) {
    final parts = period.split('-');
    if (parts.length != 2) return period;
    final year = int.tryParse(parts[0]) ?? DateTime.now().year;
    final month = int.tryParse(parts[1]) ?? DateTime.now().month;
    final shifted = DateTime(year, month + monthDelta, 1);
    return BudgetEntity.formatPeriod(shifted);
  }

  Future<void> _openSetBudgetDialog(
    BuildContext context, {
    required String currency,
    required BudgetsState budgetsState,
    BudgetEntity? initialBudget,
  }) async {
    final actorUid = context.read<AuthBloc>().state.session?.uid;
    if (actorUid == null) return;

    final result = await showDialog<SetBudgetFormResult>(
      context: context,
      builder: (_) => SetBudgetDialog(
        currency: currency,
        period: budgetsState.selectedPeriod,
        categories: budgetsState.expenseCategories,
        initialBudget: initialBudget,
      ),
    );
    if (result == null || !context.mounted) return;

    context.read<BudgetsBloc>().add(
          BudgetUpsertRequested(
            existingBudgetId: result.existingBudgetId,
            existingVersion: result.existingVersion,
            categoryId: result.categoryId,
            monthlyCap: result.monthlyCap,
            currency: currency,
            alertThresholdPercentage: result.alertThresholdPercentage,
            period: budgetsState.selectedPeriod,
            actorUid: actorUid,
          ),
        );
  }

  Future<void> _openSettleUpDialog(
    BuildContext context, {
    required SimplifiedDebt debt,
    required String payerName,
    required String payeeName,
    required String currency,
  }) async {
    final actorUid = context.read<AuthBloc>().state.session?.uid;
    if (actorUid == null) return;

    final result = await showDialog<SettleUpFormResult>(
      context: context,
      builder: (_) => SettleUpDialog(
        debt: debt,
        payerName: payerName,
        payeeName: payeeName,
        currency: currency,
      ),
    );
    if (result == null || !context.mounted) return;

    context.read<BudgetsBloc>().add(
          SettlementRecordRequested(
            payerUid: result.payerUid,
            payeeUid: result.payeeUid,
            amount: result.amount,
            currency: currency,
            note: result.note,
            actorUid: actorUid,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final currentUid = context.watch<AuthBloc>().state.session?.uid;

    return BlocConsumer<BudgetsBloc, BudgetsState>(
      listenWhen: (prev, curr) =>
          prev.errorMessage != curr.errorMessage ||
          prev.successMessage != curr.successMessage,
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.errorMessage!)),
          );
          context.read<BudgetsBloc>().add(const BudgetsFeedbackCleared());
        } else if (state.successMessage != null) {
          final msg = switch (state.successMessage) {
            'settlement_recorded' => l10n.settlementRecordedMessage,
            'budget_saved' => l10n.budgetsSetCapAction,
            _ => l10n.expensesAddAction,
          };
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg)),
          );
          context.read<BudgetsBloc>().add(const BudgetsFeedbackCleared());
        }
      },
      builder: (context, budgetsState) {
        return BlocBuilder<WorkspacesBloc, WorkspacesState>(
          builder: (context, wsState) {
            final workspace = wsState.activeWorkspace;
            final role = wsState.currentUserRole;
            final canManageBudgets = role == WorkspaceRole.owner ||
                role == WorkspaceRole.admin;
            final canEditExpenses = role == null || role.canEditContent;
            final currency =
                workspace?.baseCurrency ?? AppConstants.defaultCurrency;

            return DefaultTabController(
              length: 3,
              child: Scaffold(
                appBar: AppBar(
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.budgetsLedgerTitle),
                      if (workspace != null)
                        Text(
                          '${workspace.name} • $currency',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                  actions: [
                    IconButton(
                      tooltip: 'Previous month',
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () {
                        context.read<BudgetsBloc>().add(
                              BudgetsPeriodChanged(
                                _shiftPeriod(budgetsState.selectedPeriod, -1),
                              ),
                            );
                      },
                    ),
                    Center(
                      child: Text(
                        budgetsState.selectedPeriod,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next month',
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () {
                        context.read<BudgetsBloc>().add(
                              BudgetsPeriodChanged(
                                _shiftPeriod(budgetsState.selectedPeriod, 1),
                              ),
                            );
                      },
                    ),
                  ],
                  bottom: TabBar(
                    tabs: [
                      Tab(
                        icon: const Icon(Icons.pie_chart_outline),
                        text: l10n.budgetsTabOverview,
                      ),
                      Tab(
                        icon: const Icon(Icons.receipt_long_outlined),
                        text: l10n.budgetsTabExpenses,
                      ),
                      Tab(
                        icon: const Icon(Icons.balance_outlined),
                        text: l10n.budgetsTabBalances,
                      ),
                    ],
                  ),
                ),
                floatingActionButton: (workspace != null && canEditExpenses)
                    ? FloatingActionButton.extended(
                        onPressed: () => context.push(
                          '/workspaces/${workspace.id}/expenses/new',
                        ),
                        icon: const Icon(Icons.add),
                        label: Text(l10n.expensesAddAction),
                      )
                    : null,
                body: workspace == null
                    ? Center(child: Text(l10n.workspaceEmptyState))
                    : TabBarView(
                        children: [
                          _BudgetsOverviewTab(
                            budgetsState: budgetsState,
                            currency: currency,
                            canManageBudgets: canManageBudgets,
                            onAddOrEditBudget: (existing) =>
                                _openSetBudgetDialog(
                              context,
                              currency: currency,
                              budgetsState: budgetsState,
                              initialBudget: existing,
                            ),
                            onDeleteBudget: (budget) {
                              if (currentUid == null) return;
                              context.read<BudgetsBloc>().add(
                                    BudgetSoftDeleted(
                                      budget: budget,
                                      actorUid: currentUid,
                                    ),
                                  );
                            },
                          ),
                          _ExpensesListTab(
                            budgetsState: budgetsState,
                            currency: currency,
                            members: wsState.members,
                            currentUid: currentUid,
                            canEdit: canEditExpenses,
                            resolveMemberName: (uid) =>
                                _memberName(uid, wsState.members, currentUid),
                            onDeleteExpense: (expense) {
                              if (currentUid == null) return;
                              context.read<BudgetsBloc>().add(
                                    ExpenseSoftDeleted(
                                      expense: expense,
                                      actorUid: currentUid,
                                    ),
                                  );
                            },
                          ),
                          _BalancesTab(
                            budgetsState: budgetsState,
                            currency: currency,
                            canSettle: canEditExpenses,
                            resolveMemberName: (uid) =>
                                _memberName(uid, wsState.members, currentUid),
                            onSettleDebt: (debt) => _openSettleUpDialog(
                              context,
                              debt: debt,
                              payerName: _memberName(
                                debt.fromUid,
                                wsState.members,
                                currentUid,
                              ),
                              payeeName: _memberName(
                                debt.toUid,
                                wsState.members,
                                currentUid,
                              ),
                              currency: currency,
                            ),
                          ),
                        ],
                      ),
              ),
            );
          },
        );
      },
    );
  }
}

class _BudgetsOverviewTab extends StatelessWidget {
  const _BudgetsOverviewTab({
    required this.budgetsState,
    required this.currency,
    required this.canManageBudgets,
    required this.onAddOrEditBudget,
    required this.onDeleteBudget,
  });

  final BudgetsState budgetsState;
  final String currency;
  final bool canManageBudgets;
  final void Function(BudgetEntity? existing) onAddOrEditBudget;
  final void Function(BudgetEntity budget) onDeleteBudget;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final statuses = budgetsState.budgetStatuses;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Card(
          color: theme.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${budgetsState.selectedPeriod} • ${l10n.budgetsTabExpenses}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        CurrencyConverter.formatAmount(
                          budgetsState.totalPeriodSpend,
                          currency,
                        ),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                if (canManageBudgets)
                  FilledButton.tonalIcon(
                    onPressed: () => onAddOrEditBudget(null),
                    icon: const Icon(Icons.tune_rounded),
                    label: Text(l10n.budgetsSetCapAction),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (statuses.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.pie_chart_outline,
                    size: 40,
                    color: theme.colorScheme.outline,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.budgetsEmptyState,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          )
        else
          ...statuses.map((status) {
            final category = budgetsState.categoryById(status.budget.categoryId);
            final title = category?.name ?? l10n.budgetsGlobalLabel;
            final percentText = '${(status.ratio * 100).round()}%';

            final Color barColor;
            final Widget? alertChip;
            switch (status.alertLevel) {
              case BudgetAlertLevel.exceeded:
                barColor = theme.colorScheme.error;
                alertChip = Chip(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: theme.colorScheme.errorContainer,
                  avatar: Icon(
                    Icons.error_outline,
                    size: 16,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                  label: Text(
                    l10n.budgetsAlertExceeded,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onErrorContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              case BudgetAlertLevel.warning:
                barColor = Colors.amber.shade700;
                alertChip = Chip(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: Colors.amber.shade100,
                  avatar: Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: Colors.amber.shade900,
                  ),
                  label: Text(
                    l10n.budgetsWarningNearLimit,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.amber.shade900,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              case BudgetAlertLevel.normal:
                barColor = theme.colorScheme.primary;
                alertChip = null;
            }

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          percentText,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: barColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (canManageBudgets) ...[
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () => onAddOrEditBudget(status.budget),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: () => onDeleteBudget(status.budget),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: status.clampedProgress,
                        minHeight: 10,
                        color: barColor,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${CurrencyConverter.formatAmount(status.spentAmount, status.budget.currency)} '
                          '/ ${CurrencyConverter.formatAmount(status.budget.monthlyCap, status.budget.currency)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (alertChip != null) alertChip,
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _ExpensesListTab extends StatelessWidget {
  const _ExpensesListTab({
    required this.budgetsState,
    required this.currency,
    required this.members,
    required this.currentUid,
    required this.canEdit,
    required this.resolveMemberName,
    required this.onDeleteExpense,
  });

  final BudgetsState budgetsState;
  final String currency;
  final List<WorkspaceMemberEntity> members;
  final String? currentUid;
  final bool canEdit;
  final String Function(String uid) resolveMemberName;
  final void Function(ExpenseEntity expense) onDeleteExpense;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final items = budgetsState.expenses;

    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.expensesEmptyState,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final expense = items[index];
        final category = budgetsState.categoryById(expense.categoryId);
        final payerName = resolveMemberName(expense.paidByUid);
        final isForeign = expense.originalCurrency != currency;

        return Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.secondaryContainer,
              child: Icon(
                Icons.receipt_long,
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
            title: Text(
              expense.description,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${l10n.expensesPaidByLabel}: $payerName • '
                  '${category?.name ?? expense.categoryId}',
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        expense.splitType.firestoreValue,
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                    if (isForeign)
                      Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          '${CurrencyConverter.formatAmount(expense.originalAmount, expense.originalCurrency)} '
                          '→ ${CurrencyConverter.formatAmount(expense.baseCurrencyAmount, currency)}',
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  CurrencyConverter.formatAmount(
                    expense.baseCurrencyAmount,
                    currency,
                  ),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (canEdit)
                  InkWell(
                    onTap: () => onDeleteExpense(expense),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BalancesTab extends StatelessWidget {
  const _BalancesTab({
    required this.budgetsState,
    required this.currency,
    required this.canSettle,
    required this.resolveMemberName,
    required this.onSettleDebt,
  });

  final BudgetsState budgetsState;
  final String currency;
  final bool canSettle;
  final String Function(String uid) resolveMemberName;
  final void Function(SimplifiedDebt debt) onSettleDebt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final debts = budgetsState.simplifiedDebts;
    final balances = budgetsState.netBalances;
    final settlements = budgetsState.settlements;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Text(
          l10n.balancesSimplifiedTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        if (debts.isEmpty)
          Card(
            color: theme.colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: theme.colorScheme.onSecondaryContainer,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.balancesAllSettled,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...debts.map((debt) {
            final fromName = resolveMemberName(debt.fromUid);
            final toName = resolveMemberName(debt.toUid);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: theme.colorScheme.errorContainer,
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$fromName ${l10n.balancesOwes} $toName',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            CurrencyConverter.formatAmount(
                              debt.amount,
                              currency,
                            ),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.error,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (canSettle)
                      FilledButton.tonal(
                        onPressed: () => onSettleDebt(debt),
                        child: Text(l10n.debtSettlementAction),
                      ),
                  ],
                ),
              ),
            );
          }),
        if (balances.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: balances.entries.map((entry) {
              final name = resolveMemberName(entry.key);
              final val = entry.value;
              final sign = val > 0 ? '+' : '';
              final color = val > 0
                  ? Colors.green.shade700
                  : (val < 0 ? theme.colorScheme.error : theme.colorScheme.outline);
              return Chip(
                label: Text(
                  '$name: $sign${CurrencyConverter.formatAmount(val, currency)}',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
        if (settlements.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            l10n.balancesSettlementHistory,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          ...settlements.map((SettlementEntity settlement) {
            final payer = resolveMemberName(settlement.payerUid);
            final payee = resolveMemberName(settlement.payeeUid);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.verified_outlined, color: Colors.green),
                title: Text('$payer → $payee'),
                subtitle: settlement.note != null
                    ? Text(settlement.note!)
                    : Text(settlement.settledAt.toLocal().toString().split('.').first),
                trailing: Text(
                  CurrencyConverter.formatAmount(
                    settlement.amount,
                    settlement.currency,
                  ),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}
