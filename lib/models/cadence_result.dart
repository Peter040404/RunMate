class CadenceResult {
  final int totalSteps;
  final double currentCadence;
  final double averageCadence;
  final bool sensorActive;

  const CadenceResult({
    required this.totalSteps,
    required this.currentCadence,
    required this.averageCadence,
    required this.sensorActive,
  });

  factory CadenceResult.empty() {
    return const CadenceResult(
      totalSteps: 0,
      currentCadence: 0,
      averageCadence: 0,
      sensorActive: false,
    );
  }
}
