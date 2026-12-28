import 'package:flutter_test/flutter_test.dart';
import 'package:rideapp/core/errors/failures.dart';
import 'package:rideapp/features/scores/domain/services/weighted_score_calculator.dart';

void main() {
  group('WeightedScoreCalculator', () {
    test('computes equal-weight average rounded to 1 decimal', () {
      final overall = WeightedScoreCalculator.calculateOverall(
        ratings: const {'route': 9.0, 'scenery': 8.0, 'safety': 7.5},
      );
      expect(overall, 8.2);
    });

    test('applies custom category weights accurately', () {
      // (10.0 * 3.0 + 6.0 * 1.0) / 4.0 = 36 / 4 = 9.0
      final overall = WeightedScoreCalculator.calculateOverall(
        ratings: const {'route_quality': 10.0, 'pit_stops': 6.0},
        weights: const {'route_quality': 3.0, 'pit_stops': 1.0},
      );
      expect(overall, 9.0);
    });

    test('clamps out-of-range ratings into [1.0, 10.0]', () {
      final low = WeightedScoreCalculator.calculateOverall(
        ratings: const {'a': -5.0, 'b': 0.0},
      );
      expect(low, 1.0);

      final high = WeightedScoreCalculator.calculateOverall(
        ratings: const {'a': 15.0, 'b': 12.0},
      );
      expect(high, 10.0);
    });

    test('throws ValidationFailure for empty ratings or zero total weight', () {
      expect(
        () => WeightedScoreCalculator.calculateOverall(ratings: const {}),
        throwsA(isA<ValidationFailure>()),
      );
      expect(
        () => WeightedScoreCalculator.calculateOverall(
          ratings: const {'a': 8.0},
          weights: const {'a': 0.0},
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });
}
