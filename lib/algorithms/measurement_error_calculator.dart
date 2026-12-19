class MeasurementError {
  final double absoluteError;
  final double? percentageError;

  const MeasurementError(this.absoluteError, this.percentageError);
}

class MeasurementErrorCalculator {
  const MeasurementErrorCalculator();

  MeasurementError calculate({
    required double reference,
    required double measured,
  }) {
    final safeReference = reference.isFinite && reference >= 0 ? reference : 0;
    final safeMeasured = measured.isFinite && measured >= 0 ? measured : 0;
    final double error = (safeMeasured - safeReference).abs().toDouble();
    return MeasurementError(
      error,
      safeReference > 0 ? error / safeReference * 100 : null,
    );
  }
}
