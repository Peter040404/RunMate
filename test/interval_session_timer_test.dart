import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/algorithms/interval_session_timer.dart';

void main() {
  test('moves from work to recovery and next repetition', () {
    final timer = IntervalSessionTimer(
      workSeconds: 2,
      recoverySeconds: 1,
      repetitions: 2,
    );
    expect(timer.tick().secondsRemaining, 1);
    final recovery = timer.tick();
    expect(recovery.phase, IntervalPhase.recovery);
    expect(recovery.phaseChanged, isTrue);
    final nextWork = timer.tick();
    expect(nextWork.phase, IntervalPhase.work);
    expect(nextWork.repetition, 2);
  });

  test('completes after final work repetition', () {
    final timer = IntervalSessionTimer(
      workSeconds: 1,
      recoverySeconds: 1,
      repetitions: 1,
    );
    final result = timer.tick();
    expect(result.phase, IntervalPhase.complete);
    expect(result.secondsRemaining, 0);
  });
}
