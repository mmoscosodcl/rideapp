import 'package:rideapp/core/errors/failures.dart';

/// Pure domain FX conversion helper with offline reference rates.
///
/// Rates are expressed as "1 unit of [fromCurrency] = X units of [toCurrency]".
/// When an expense is entered offline in a foreign currency, the UI uses
/// [defaultRate] as an immediate estimate and enqueues a `RESOLVE_FX`
/// [PendingJob] for later server reconciliation.
class CurrencyConverter {
  const CurrencyConverter._();

  /// Reference USD-per-1-unit rates for offline fallback.
  static const Map<String, double> _usdPerUnit = <String, double>{
    'USD': 1.0,
    'EUR': 1.08,
    'CLP': 0.00105,
    'ARS': 0.00095,
    'MXN': 0.050,
    'BRL': 0.175,
  };

  /// Returns an offline reference exchange rate (`1 fromCurrency -> toCurrency`).
  static double defaultRate({
    required String fromCurrency,
    required String toCurrency,
  }) {
    final from = fromCurrency.toUpperCase();
    final to = toCurrency.toUpperCase();
    if (from == to) return 1.0;

    final fromUsd = _usdPerUnit[from];
    final toUsd = _usdPerUnit[to];
    if (fromUsd == null || toUsd == null || toUsd == 0) {
      return 1.0;
    }

    final raw = fromUsd / toUsd;
    // Keep up to 6 significant decimal digits for clean UI display.
    return double.parse(raw.toStringAsFixed(6));
  }

  /// Converts [originalAmount] into the workspace base currency using
  /// [exchangeRateAtEntry], rounded to cent precision (2 decimal places).
  static double convertToBase({
    required double originalAmount,
    required double exchangeRateAtEntry,
  }) {
    if (originalAmount <= 0 || !originalAmount.isFinite) {
      throw const ValidationFailure('Expense amount must be greater than zero.');
    }
    if (exchangeRateAtEntry <= 0 || !exchangeRateAtEntry.isFinite) {
      throw const ValidationFailure(
        'Exchange rate must be greater than zero.',
      );
    }
    final raw = originalAmount * exchangeRateAtEntry;
    final rounded = (raw * 100).round() / 100;
    if (rounded <= 0) {
      throw const ValidationFailure(
        'Converted base currency amount must be at least 0.01.',
      );
    }
    return rounded;
  }

  /// Formats a numeric amount cleanly with its ISO 4217 code.
  static String formatAmount(double amount, String currency) {
    final code = currency.toUpperCase();
    if (code == 'CLP' && (amount - amount.roundToDouble()).abs() < 0.005) {
      return '$code ${amount.round()}';
    }
    return '$code ${amount.toStringAsFixed(2)}';
  }
}
