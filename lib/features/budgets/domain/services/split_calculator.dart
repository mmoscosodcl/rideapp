import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/budgets/domain/entities/expense_entity.dart';

/// Pure, cent-safe Splitwise-style expense split calculator
/// supporting `EQUAL`, `EXACT`, `PERCENTAGE`, and `SHARES` modes.
class SplitCalculator {
  const SplitCalculator._();

  static int _toCents(double amount) => (amount * 100).round();

  static double _fromCents(int cents) => cents / 100.0;

  static void _validateTotal(double baseCurrencyAmount) {
    if (!baseCurrencyAmount.isFinite || baseCurrencyAmount <= 0) {
      throw const ValidationFailure(
        'Base currency amount must be greater than zero.',
      );
    }
  }

  /// Splits [baseCurrencyAmount] equally among [participantUids], distributing
  /// indivisible remainder cents deterministically across the first participants
  /// so the sum of splits matches [baseCurrencyAmount] to the exact cent.
  static List<ExpenseSplit> calculateEqual({
    required double baseCurrencyAmount,
    required List<String> participantUids,
  }) {
    _validateTotal(baseCurrencyAmount);
    final uniqueUids = participantUids
        .map((u) => u.trim())
        .where((u) => u.isNotEmpty)
        .toSet()
        .toList();
    if (uniqueUids.isEmpty) {
      throw const ValidationFailure(
        'Select at least one participant for the split.',
      );
    }

    final totalCents = _toCents(baseCurrencyAmount);
    final count = uniqueUids.length;
    final baseShareCents = totalCents ~/ count;
    final remainderCents = totalCents % count;

    return List<ExpenseSplit>.generate(count, (index) {
      final cents = baseShareCents + (index < remainderCents ? 1 : 0);
      return ExpenseSplit(
        uid: uniqueUids[index],
        amount: _fromCents(cents),
      );
    });
  }

  /// Validates and builds `EXACT` splits where explicit participant amounts
  /// must sum to [baseCurrencyAmount] within ±0.01 tolerance.
  static List<ExpenseSplit> calculateExact({
    required double baseCurrencyAmount,
    required Map<String, double> exactAmountsByUid,
  }) {
    _validateTotal(baseCurrencyAmount);
    if (exactAmountsByUid.isEmpty) {
      throw const ValidationFailure(
        'Provide exact amounts for at least one participant.',
      );
    }

    final targetCents = _toCents(baseCurrencyAmount);
    var sumCents = 0;
    final splits = <ExpenseSplit>[];

    for (final entry in exactAmountsByUid.entries) {
      final uid = entry.key.trim();
      final amount = entry.value;
      if (uid.isEmpty || !amount.isFinite || amount < 0) {
        throw const ValidationFailure(
          'Exact split amounts must be zero or positive.',
        );
      }
      final cents = _toCents(amount);
      sumCents += cents;
      if (cents > 0) {
        splits.add(ExpenseSplit(uid: uid, amount: _fromCents(cents)));
      }
    }

    if (splits.isEmpty) {
      throw const ValidationFailure(
        'At least one participant must have a positive exact amount.',
      );
    }

    if ((sumCents - targetCents).abs() > 1) {
      throw ValidationFailure(
        'Exact split total (${_fromCents(sumCents).toStringAsFixed(2)}) '
        'must equal ${baseCurrencyAmount.toStringAsFixed(2)}.',
      );
    }

    return splits;
  }

  /// Validates and builds `PERCENTAGE` splits whose percentages must sum to
  /// `100%` (±0.01 tolerance), with cent-safe rounding residual reconciliation.
  static List<ExpenseSplit> calculatePercentage({
    required double baseCurrencyAmount,
    required Map<String, double> percentagesByUid,
  }) {
    _validateTotal(baseCurrencyAmount);
    if (percentagesByUid.isEmpty) {
      throw const ValidationFailure(
        'Provide percentages for at least one participant.',
      );
    }

    var totalPercent = 0.0;
    final validEntries = <MapEntry<String, double>>[];

    for (final entry in percentagesByUid.entries) {
      final uid = entry.key.trim();
      final pct = entry.value;
      if (uid.isEmpty || !pct.isFinite || pct < 0 || pct > 100) {
        throw const ValidationFailure(
          'Percentages must be between 0% and 100%.',
        );
      }
      totalPercent += pct;
      if (pct > 0) {
        validEntries.add(MapEntry(uid, pct));
      }
    }

    if (validEntries.isEmpty || (totalPercent - 100.0).abs() > 0.01) {
      throw ValidationFailure(
        'Split percentages must sum to 100% (currently ${totalPercent.toStringAsFixed(2)}%).',
      );
    }

    final totalCents = _toCents(baseCurrencyAmount);
    final rawCents = <int>[];
    final fractions = <double>[];
    var allocated = 0;

    for (final entry in validEntries) {
      final exact = totalCents * (entry.value / 100.0);
      final floored = exact.floor();
      rawCents.add(floored);
      fractions.add(exact - floored);
      allocated += floored;
    }

    // Distribute remaining cents to participants with the largest fractional parts.
    var remainder = totalCents - allocated;
    final indices = List<int>.generate(validEntries.length, (i) => i)
      ..sort((a, b) => fractions[b].compareTo(fractions[a]));
    for (var i = 0; i < remainder; i++) {
      rawCents[indices[i % indices.length]] += 1;
    }

    return List<ExpenseSplit>.generate(validEntries.length, (i) {
      return ExpenseSplit(
        uid: validEntries[i].key,
        amount: _fromCents(rawCents[i]),
        percentage: double.parse(validEntries[i].value.toStringAsFixed(2)),
      );
    });
  }

  /// Validates and builds `SHARES` weighted splits (e.g. 2 shares vs 1 share),
  /// with cent-safe rounding residual reconciliation.
  static List<ExpenseSplit> calculateShares({
    required double baseCurrencyAmount,
    required Map<String, double> sharesByUid,
  }) {
    _validateTotal(baseCurrencyAmount);
    if (sharesByUid.isEmpty) {
      throw const ValidationFailure(
        'Provide shares for at least one participant.',
      );
    }

    var totalShares = 0.0;
    final validEntries = <MapEntry<String, double>>[];

    for (final entry in sharesByUid.entries) {
      final uid = entry.key.trim();
      final share = entry.value;
      if (uid.isEmpty || !share.isFinite || share < 0) {
        throw const ValidationFailure('Shares must be zero or positive.');
      }
      totalShares += share;
      if (share > 0) {
        validEntries.add(MapEntry(uid, share));
      }
    }

    if (validEntries.isEmpty || totalShares <= 0) {
      throw const ValidationFailure(
        'Total shares must be greater than zero.',
      );
    }

    final totalCents = _toCents(baseCurrencyAmount);
    final rawCents = <int>[];
    final fractions = <double>[];
    var allocated = 0;

    for (final entry in validEntries) {
      final exact = totalCents * (entry.value / totalShares);
      final floored = exact.floor();
      rawCents.add(floored);
      fractions.add(exact - floored);
      allocated += floored;
    }

    final remainder = totalCents - allocated;
    final indices = List<int>.generate(validEntries.length, (i) => i)
      ..sort((a, b) => fractions[b].compareTo(fractions[a]));
    for (var i = 0; i < remainder; i++) {
      rawCents[indices[i % indices.length]] += 1;
    }

    return List<ExpenseSplit>.generate(validEntries.length, (i) {
      return ExpenseSplit(
        uid: validEntries[i].key,
        amount: _fromCents(rawCents[i]),
        shares: validEntries[i].value,
      );
    });
  }
}
