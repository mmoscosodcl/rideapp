import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:rideapp/core/constants/app_constants.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/core/services/pending_job.dart';
import 'package:rideapp/core/services/sync_queue_bloc.dart';
import 'package:rideapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rideapp/features/budgets/domain/entities/expense_entity.dart';
import 'package:rideapp/features/budgets/domain/services/currency_converter.dart';
import 'package:rideapp/features/budgets/domain/services/split_calculator.dart';
import 'package:rideapp/features/budgets/presentation/bloc/budgets_bloc.dart';
import 'package:rideapp/features/budgets/presentation/bloc/budgets_event.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_member_entity.dart';
import 'package:rideapp/features/workspaces/domain/entities/workspace_role.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_bloc.dart';
import 'package:rideapp/features/workspaces/presentation/bloc/workspaces_state.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({
    super.key,
    required this.workspaceId,
  });

  final String workspaceId;

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  final _rateController = TextEditingController(text: '1.0');

  final Map<String, TextEditingController> _memberValueControllers =
      <String, TextEditingController>{};

  late String _baseCurrency;
  late String _selectedCurrency;
  String _paidByUid = '';
  String? _selectedCategoryId;
  SplitType _splitType = SplitType.equal;
  final Set<String> _equalParticipants = <String>{};
  String? _splitValidationError;
  List<WorkspaceMemberEntity> _participants = const <WorkspaceMemberEntity>[];

  @override
  void initState() {
    super.initState();
    final wsState = context.read<WorkspacesBloc>().state;
    final authState = context.read<AuthBloc>().state;
    final budgetsState = context.read<BudgetsBloc>().state;

    final currentUid = authState.session?.uid ?? '';
    final currentName = authState.profile?.displayName ??
        authState.session?.displayName ??
        'Me';

    _baseCurrency =
        wsState.activeWorkspace?.baseCurrency ?? AppConstants.defaultCurrency;
    _selectedCurrency = _baseCurrency;

    final categories = budgetsState.expenseCategories;
    _selectedCategoryId = categories.isNotEmpty ? categories.first.id : 'general';

    _syncParticipants(
      wsState.members,
      fallbackUid: currentUid,
      fallbackName: currentName,
    );
  }

  void _syncParticipants(
    List<WorkspaceMemberEntity> incomingMembers, {
    required String fallbackUid,
    required String fallbackName,
  }) {
    final members = incomingMembers.isNotEmpty
        ? incomingMembers
        : <WorkspaceMemberEntity>[
            WorkspaceMemberEntity(
              uid: fallbackUid,
              displayName: fallbackName,
              role: WorkspaceRole.owner,
              invitedBy: fallbackUid,
            ),
          ];
    _participants = members;
    if (!members.any((m) => m.uid == _paidByUid)) {
      _paidByUid = members.any((m) => m.uid == fallbackUid)
          ? fallbackUid
          : members.first.uid;
    }
    for (final member in members) {
      _equalParticipants.add(member.uid);
      _memberValueControllers.putIfAbsent(
        member.uid,
        TextEditingController.new,
      );
    }
    _seedDefaultModeInputs(_splitType);
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    _rateController.dispose();
    for (final ctrl in _memberValueControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  double get _parsedOriginalAmount =>
      double.tryParse(_amountController.text.trim().replaceAll(',', '.')) ??
      0.0;

  double get _parsedRate =>
      _selectedCurrency == _baseCurrency
          ? 1.0
          : (double.tryParse(_rateController.text.trim().replaceAll(',', '.')) ??
              0.0);

  double get _computedBaseAmount {
    final amt = _parsedOriginalAmount;
    final rate = _parsedRate;
    if (amt <= 0 || rate <= 0) return 0.0;
    return ((amt * rate) * 100).round() / 100;
  }

  void _onCurrencyChanged(String currency) {
    setState(() {
      _selectedCurrency = currency;
      final defaultRate = CurrencyConverter.defaultRate(
        fromCurrency: currency,
        toCurrency: _baseCurrency,
      );
      _rateController.text = defaultRate.toString();
      _splitValidationError = null;
    });
  }

  void _seedDefaultModeInputs(SplitType mode) {
    final count = _participants.length;
    if (count == 0) return;

    if (mode == SplitType.percentage) {
      final basePct = (100.0 / count);
      var running = 0.0;
      for (var i = 0; i < count; i++) {
        final uid = _participants[i].uid;
        final val = i == count - 1
            ? double.parse((100.0 - running).toStringAsFixed(2))
            : double.parse(basePct.toStringAsFixed(2));
        running += val;
        _memberValueControllers[uid]?.text = val.toString();
      }
    } else if (mode == SplitType.shares) {
      for (final member in _participants) {
        _memberValueControllers[member.uid]?.text = '1';
      }
    } else if (mode == SplitType.exact) {
      final total = _computedBaseAmount;
      if (total > 0) {
        final equal = SplitCalculator.calculateEqual(
          baseCurrencyAmount: total,
          participantUids: _participants.map((m) => m.uid).toList(),
        );
        for (final split in equal) {
          _memberValueControllers[split.uid]?.text =
              split.amount.toStringAsFixed(2);
        }
      } else {
        for (final member in _participants) {
          _memberValueControllers[member.uid]?.text = '0';
        }
      }
    }
  }

  void _onSplitTypeChanged(SplitType next) {
    setState(() {
      _splitType = next;
      _splitValidationError = null;
      _seedDefaultModeInputs(next);
    });
  }

  List<ExpenseSplit>? _computeSplitsOrSetError(double baseAmount) {
    try {
      switch (_splitType) {
        case SplitType.equal:
          return SplitCalculator.calculateEqual(
            baseCurrencyAmount: baseAmount,
            participantUids: _equalParticipants.toList(),
          );
        case SplitType.exact:
          final map = <String, double>{};
          for (final m in _participants) {
            final raw = _memberValueControllers[m.uid]?.text.trim() ?? '0';
            map[m.uid] = double.tryParse(raw.replaceAll(',', '.')) ?? 0.0;
          }
          return SplitCalculator.calculateExact(
            baseCurrencyAmount: baseAmount,
            exactAmountsByUid: map,
          );
        case SplitType.percentage:
          final map = <String, double>{};
          for (final m in _participants) {
            final raw = _memberValueControllers[m.uid]?.text.trim() ?? '0';
            map[m.uid] = double.tryParse(raw.replaceAll(',', '.')) ?? 0.0;
          }
          return SplitCalculator.calculatePercentage(
            baseCurrencyAmount: baseAmount,
            percentagesByUid: map,
          );
        case SplitType.shares:
          final map = <String, double>{};
          for (final m in _participants) {
            final raw = _memberValueControllers[m.uid]?.text.trim() ?? '0';
            map[m.uid] = double.tryParse(raw.replaceAll(',', '.')) ?? 0.0;
          }
          return SplitCalculator.calculateShares(
            baseCurrencyAmount: baseAmount,
            sharesByUid: map,
          );
      }
    } on ValidationFailure catch (failure) {
      setState(() => _splitValidationError = failure.message);
      return null;
    }
  }

  void _submit() {
    setState(() => _splitValidationError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final originalAmount = _parsedOriginalAmount;
    final rate = _parsedRate;
    late final double baseAmount;
    try {
      baseAmount = CurrencyConverter.convertToBase(
        originalAmount: originalAmount,
        exchangeRateAtEntry: rate,
      );
    } on ValidationFailure catch (f) {
      setState(() => _splitValidationError = f.message);
      return;
    }

    final splits = _computeSplitsOrSetError(baseAmount);
    if (splits == null) return;

    final actorUid = context.read<AuthBloc>().state.session?.uid ?? _paidByUid;

    // Enqueue RESOLVE_FX job if logging a foreign-currency expense while offline.
    final syncBloc = context.read<SyncQueueBloc>();
    if (!syncBloc.state.isOnline && _selectedCurrency != _baseCurrency) {
      final now = DateTime.now();
      syncBloc.add(
        SyncQueueJobEnqueued(
          PendingJob(
            id: 'fx_${now.microsecondsSinceEpoch}',
            actionType: PendingJobAction.resolveFx,
            payload: <String, dynamic>{
              'workspaceId': widget.workspaceId,
              'fromCurrency': _selectedCurrency,
              'toCurrency': _baseCurrency,
              'originalAmount': originalAmount,
            },
            createdAt: now,
          ),
        ),
      );
    }

    context.read<BudgetsBloc>().add(
          ExpenseCreateRequested(
            description: _descriptionController.text.trim(),
            paidByUid: _paidByUid,
            originalAmount: (originalAmount * 100).round() / 100,
            originalCurrency: _selectedCurrency,
            exchangeRateAtEntry: rate,
            baseCurrencyAmount: baseAmount,
            splitType: _splitType,
            splits: splits,
            categoryId: _selectedCategoryId ?? 'general',
            expenseDate: DateTime.now(),
            actorUid: actorUid,
          ),
        );

    context.pop();
  }

  List<ExpenseSplit> _previewSplits() {
    final baseAmount = _computedBaseAmount;
    if (baseAmount <= 0) return const <ExpenseSplit>[];
    try {
      switch (_splitType) {
        case SplitType.equal:
          return SplitCalculator.calculateEqual(
            baseCurrencyAmount: baseAmount,
            participantUids: _equalParticipants.toList(),
          );
        case SplitType.exact:
          final map = <String, double>{
            for (final m in _participants)
              m.uid: double.tryParse(
                    (_memberValueControllers[m.uid]?.text ?? '')
                        .trim()
                        .replaceAll(',', '.'),
                  ) ??
                  0.0,
          };
          return SplitCalculator.calculateExact(
            baseCurrencyAmount: baseAmount,
            exactAmountsByUid: map,
          );
        case SplitType.percentage:
          final map = <String, double>{
            for (final m in _participants)
              m.uid: double.tryParse(
                    (_memberValueControllers[m.uid]?.text ?? '')
                        .trim()
                        .replaceAll(',', '.'),
                  ) ??
                  0.0,
          };
          return SplitCalculator.calculatePercentage(
            baseCurrencyAmount: baseAmount,
            percentagesByUid: map,
          );
        case SplitType.shares:
          final map = <String, double>{
            for (final m in _participants)
              m.uid: double.tryParse(
                    (_memberValueControllers[m.uid]?.text ?? '')
                        .trim()
                        .replaceAll(',', '.'),
                  ) ??
                  0.0,
          };
          return SplitCalculator.calculateShares(
            baseCurrencyAmount: baseAmount,
            sharesByUid: map,
          );
      }
    } catch (_) {
      return const <ExpenseSplit>[];
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final categories = context.watch<BudgetsBloc>().state.expenseCategories;
    final preview = _previewSplits();
    final previewByUid = <String, double>{
      for (final s in preview) s.uid: s.amount,
    };
    final isForeignCurrency = _selectedCurrency != _baseCurrency;

    return BlocListener<WorkspacesBloc, WorkspacesState>(
      listenWhen: (prev, curr) => prev.members != curr.members,
      listener: (context, wsState) {
        final authState = context.read<AuthBloc>().state;
        setState(() {
          _syncParticipants(
            wsState.members,
            fallbackUid: authState.session?.uid ?? '',
            fallbackName: authState.profile?.displayName ??
                authState.session?.displayName ??
                'Me',
          );
        });
      },
      child: Scaffold(
      appBar: AppBar(
        title: Text(l10n.expensesCreateTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(
              onPressed: _submit,
              child: Text(l10n.commonSave),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _descriptionController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.expensesDescriptionLabel,
                prefixIcon: const Icon(Icons.receipt_long_outlined),
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return l10n.expensesDescriptionError;
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n.expensesAmountLabel,
                      prefixIcon: const Icon(Icons.attach_money),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (value) {
                      final parsed = double.tryParse(
                        (value ?? '').trim().replaceAll(',', '.'),
                      );
                      if (parsed == null || parsed <= 0) {
                        return l10n.expensesAmountError;
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedCurrency,
                    decoration: InputDecoration(
                      labelText: l10n.expensesCurrencyLabel,
                      border: const OutlineInputBorder(),
                    ),
                    items: AppConstants.supportedCurrencies
                        .map(
                          (code) => DropdownMenuItem<String>(
                            value: code,
                            child: Text(code),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) _onCurrencyChanged(val);
                    },
                  ),
                ),
              ],
            ),
            if (isForeignCurrency) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _rateController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText:
                            '${l10n.expensesExchangeRateLabel} (1 $_selectedCurrency → $_baseCurrency)',
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Chip(
                    avatar: const Icon(Icons.currency_exchange, size: 18),
                    label: Text(
                      '${l10n.expensesBaseEquivalent}: '
                      '${CurrencyConverter.formatAmount(_computedBaseAmount, _baseCurrency)}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: categories.any((c) => c.id == _selectedCategoryId)
                        ? _selectedCategoryId
                        : (categories.isNotEmpty ? categories.first.id : null),
                    decoration: InputDecoration(
                      labelText: l10n.budgetsCategoryLabel,
                      border: const OutlineInputBorder(),
                    ),
                    items: categories.isEmpty
                        ? const [
                            DropdownMenuItem<String>(
                              value: 'general',
                              child: Text('General'),
                            ),
                          ]
                        : categories
                            .map(
                              (c) => DropdownMenuItem<String>(
                                value: c.id,
                                child: Text(c.name),
                              ),
                            )
                            .toList(),
                    onChanged: (val) => setState(() => _selectedCategoryId = val),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _paidByUid,
                    decoration: InputDecoration(
                      labelText: l10n.expensesPaidByLabel,
                      border: const OutlineInputBorder(),
                    ),
                    items: _participants
                        .map(
                          (m) => DropdownMenuItem<String>(
                            value: m.uid,
                            child: Text(
                              m.displayName,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _paidByUid = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              l10n.expensesSplitTypeLabel,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<SplitType>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment<SplitType>(
                  value: SplitType.equal,
                  label: Text(l10n.expensesSplitEqual),
                ),
                ButtonSegment<SplitType>(
                  value: SplitType.exact,
                  label: Text(l10n.expensesSplitExact),
                ),
                ButtonSegment<SplitType>(
                  value: SplitType.percentage,
                  label: Text(l10n.expensesSplitPercentage),
                ),
                ButtonSegment<SplitType>(
                  value: SplitType.shares,
                  label: Text(l10n.expensesSplitShares),
                ),
              ],
              selected: <SplitType>{_splitType},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) _onSplitTypeChanged(set.first);
              },
            ),
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: _participants.map((member) {
                    final previewAmt = previewByUid[member.uid];
                    if (_splitType == SplitType.equal) {
                      final selected = _equalParticipants.contains(member.uid);
                      return CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: selected,
                        title: Text(member.displayName),
                        subtitle: Text(
                          selected && previewAmt != null
                              ? CurrencyConverter.formatAmount(
                                  previewAmt,
                                  _baseCurrency,
                                )
                              : '—',
                        ),
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              _equalParticipants.add(member.uid);
                            } else {
                              _equalParticipants.remove(member.uid);
                            }
                            _splitValidationError = null;
                          });
                        },
                      );
                    }

                    final suffix = switch (_splitType) {
                      SplitType.exact => _baseCurrency,
                      SplitType.percentage => '%',
                      SplitType.shares => 'x',
                      SplitType.equal => '',
                    };

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  member.displayName,
                                  style: theme.textTheme.bodyLarge,
                                ),
                                if (previewAmt != null)
                                  Text(
                                    CurrencyConverter.formatAmount(
                                      previewAmt,
                                      _baseCurrency,
                                    ),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 112,
                            child: TextFormField(
                              controller: _memberValueControllers[member.uid],
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              textAlign: TextAlign.end,
                              decoration: InputDecoration(
                                isDense: true,
                                suffixText: suffix,
                                border: const OutlineInputBorder(),
                              ),
                              onChanged: (_) => setState(() {
                                _splitValidationError = null;
                              }),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            if (_splitValidationError != null) ...[
              const SizedBox(height: 10),
              Text(
                _splitValidationError!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.check_rounded),
              label: Text(l10n.expensesAddAction),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
