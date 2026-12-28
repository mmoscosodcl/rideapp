import 'package:flutter/material.dart';
import 'package:rideapp/core/l10n/generated/app_localizations.dart';
import 'package:rideapp/features/budgets/domain/entities/budget_entity.dart';
import 'package:rideapp/features/budgets/domain/entities/workspace_category_entity.dart';

class SetBudgetFormResult {
  const SetBudgetFormResult({
    this.existingBudgetId,
    this.existingVersion = 0,
    this.categoryId,
    required this.monthlyCap,
    required this.alertThresholdPercentage,
  });

  final String? existingBudgetId;
  final int existingVersion;
  final String? categoryId;
  final double monthlyCap;
  final double alertThresholdPercentage;
}

/// Dedicated StatefulWidget dialog so its [TextEditingController] is disposed
/// strictly inside [State.dispose] (after exit fade animation completes).
class SetBudgetDialog extends StatefulWidget {
  const SetBudgetDialog({
    super.key,
    required this.currency,
    required this.period,
    required this.categories,
    this.initialBudget,
  });

  final String currency;
  final String period;
  final List<WorkspaceCategoryEntity> categories;
  final BudgetEntity? initialBudget;

  @override
  State<SetBudgetDialog> createState() => _SetBudgetDialogState();
}

class _SetBudgetDialogState extends State<SetBudgetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _capController;
  String? _selectedCategoryId;
  late double _thresholdPercent;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialBudget;
    _capController = TextEditingController(
      text: initial != null ? initial.monthlyCap.toStringAsFixed(2) : '',
    );
    _selectedCategoryId = initial?.categoryId;
    _thresholdPercent =
        ((initial?.alertThresholdPercentage ?? 0.85) * 100).roundToDouble();
  }

  @override
  void dispose() {
    _capController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final parsed = double.tryParse(_capController.text.trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) return;

    Navigator.of(context).pop(
      SetBudgetFormResult(
        existingBudgetId: widget.initialBudget?.id,
        existingVersion: widget.initialBudget?.version ?? 0,
        categoryId: _selectedCategoryId,
        monthlyCap: (parsed * 100).round() / 100,
        alertThresholdPercentage: (_thresholdPercent / 100.0).clamp(0.1, 1.0),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text('${l10n.budgetsSetCapAction} (${widget.period})'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String?>(
                initialValue: _selectedCategoryId,
                decoration: InputDecoration(
                  labelText: l10n.budgetsCategoryLabel,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(l10n.budgetsGlobalLabel),
                  ),
                  ...widget.categories.map(
                    (cat) => DropdownMenuItem<String?>(
                      value: cat.id,
                      child: Text(cat.name),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() => _selectedCategoryId = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _capController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: '${l10n.budgetsMonthlyCapLabel} (${widget.currency})',
                  prefixText: '${widget.currency} ',
                  border: const OutlineInputBorder(),
                ),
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
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l10n.budgetsThresholdLabel),
                  Text(
                    '${_thresholdPercent.round()}%',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
              Slider(
                value: _thresholdPercent,
                min: 50,
                max: 100,
                divisions: 10,
                label: '${_thresholdPercent.round()}%',
                onChanged: (val) => setState(() => _thresholdPercent = val),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
