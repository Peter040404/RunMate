import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/algorithms/measurement_error_calculator.dart';

void main() {
  const calculator = MeasurementErrorCalculator();
  test('calculates absolute and percentage measurement error', () {
    final result = calculator.calculate(reference: 5, measured: 4.8);
    expect(result.absoluteError, closeTo(0.2, 0.0001));
    expect(result.percentageError, closeTo(4, 0.0001));
  });
  test('does not divide by a zero reference', () {
    expect(
      calculator.calculate(reference: 0, measured: 1).percentageError,
      isNull,
    );
  });
}
