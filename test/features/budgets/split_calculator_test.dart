import 'package:flutter_test/flutter_test.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/budgets/domain/services/currency_converter.dart';
import 'package:rideapp/features/budgets/domain/services/split_calculator.dart';

void main() {
  group('SplitCalculator', () {
    test('EQUAL distributes indivisible remainder cents deterministically', () {
      final splits = SplitCalculator.calculateEqual(
        baseCurrencyAmount: 100.00,
        participantUids: const ['u1', 'u2', 'u3'],
      );

      expect(splits.length, 3);
      expect(splits[0].amount, 33.34);
      expect(splits[1].amount, 33.33);
      expect(splits[2].amount, 33.33);
      final sum = splits.fold<double>(0, (acc, s) => acc + s.amount);
      expect(sum, closeTo(100.00, 0.0001));
    });

    test('EQUAL rejects empty participants', () {
      expect(
        () => SplitCalculator.calculateEqual(
          baseCurrencyAmount: 50.0,
          participantUids: const [],
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('EXACT accepts matching totals and rejects mismatches', () {
      final splits = SplitCalculator.calculateExact(
        baseCurrencyAmount: 75.50,
        exactAmountsByUid: const {'u1': 50.00, 'u2': 25.50},
      );
      expect(splits.length, 2);
      expect(splits[0].amount, 50.00);
      expect(splits[1].amount, 25.50);

      expect(
        () => SplitCalculator.calculateExact(
          baseCurrencyAmount: 75.50,
          exactAmountsByUid: const {'u1': 50.00, 'u2': 20.00},
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('PERCENTAGE reconciles cent rounding and rejects non-100% sums', () {
      final splits = SplitCalculator.calculatePercentage(
        baseCurrencyAmount: 100.00,
        percentagesByUid: const {'u1': 60.0, 'u2': 40.0},
      );
      expect(splits[0].amount, 60.00);
      expect(splits[0].percentage, 60.0);
      expect(splits[1].amount, 40.00);
      expect(splits[1].percentage, 40.0);

      final oddSplits = SplitCalculator.calculatePercentage(
        baseCurrencyAmount: 10.00,
        percentagesByUid: const {'u1': 33.33, 'u2': 33.33, 'u3': 33.34},
      );
      final total = oddSplits.fold<double>(0, (acc, s) => acc + s.amount);
      expect(total, closeTo(10.00, 0.0001));

      expect(
        () => SplitCalculator.calculatePercentage(
          baseCurrencyAmount: 100.00,
          percentagesByUid: const {'u1': 60.0, 'u2': 30.0},
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('SHARES weights proportionally and reconciles remainder cents', () {
      final splits = SplitCalculator.calculateShares(
        baseCurrencyAmount: 90.00,
        sharesByUid: const {'u1': 2, 'u2': 1},
      );
      expect(splits[0].amount, 60.00);
      expect(splits[0].shares, 2);
      expect(splits[1].amount, 30.00);
      expect(splits[1].shares, 1);

      expect(
        () => SplitCalculator.calculateShares(
          baseCurrencyAmount: 90.00,
          sharesByUid: const {'u1': 0, 'u2': 0},
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });

  group('CurrencyConverter', () {
    test('returns 1.0 for identical currencies and reference rate for pairs', () {
      expect(
        CurrencyConverter.defaultRate(fromCurrency: 'USD', toCurrency: 'USD'),
        1.0,
      );
      final clpToUsd = CurrencyConverter.defaultRate(
        fromCurrency: 'CLP',
        toCurrency: 'USD',
      );
      expect(clpToUsd, greaterThan(0));
      expect(clpToUsd, lessThan(0.01));
    });

    test('converts foreign amounts with cent precision and validates inputs', () {
      expect(
        CurrencyConverter.convertToBase(
          originalAmount: 100.0,
          exchangeRateAtEntry: 1.08,
        ),
        108.00,
      );
      expect(
        () => CurrencyConverter.convertToBase(
          originalAmount: 0,
          exchangeRateAtEntry: 1.0,
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });
}
