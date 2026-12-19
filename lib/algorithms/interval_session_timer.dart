enum IntervalPhase { work, recovery, complete }

class IntervalSessionState {
  final IntervalPhase phase;
  final int repetition;
  final int totalRepetitions;
  final int secondsRemaining;
  final bool phaseChanged;

  const IntervalSessionState({
    required this.phase,
    required this.repetition,
    required this.totalRepetitions,
    required this.secondsRemaining,
    this.phaseChanged = false,
  });
}

class IntervalSessionTimer {
  final int workSeconds;
  final int recoverySeconds;
  final int repetitions;
  int _elapsedInPhase = 0;
  int _repetition = 1;
  IntervalPhase _phase = IntervalPhase.work;

  IntervalSessionTimer({
    required this.workSeconds,
    required this.recoverySeconds,
    required this.repetitions,
  }) : assert(workSeconds > 0),
       assert(recoverySeconds > 0),
       assert(repetitions > 0);

  IntervalSessionState get state => IntervalSessionState(
    phase: _phase,
    repetition: _repetition,
    totalRepetitions: repetitions,
    secondsRemaining: switch (_phase) {
      IntervalPhase.work => workSeconds - _elapsedInPhase,
      IntervalPhase.recovery => recoverySeconds - _elapsedInPhase,
      IntervalPhase.complete => 0,
    },
  );

  IntervalSessionState tick() {
    if (_phase == IntervalPhase.complete) return state;
    _elapsedInPhase++;
    bool changed = false;
    if (_phase == IntervalPhase.work && _elapsedInPhase >= workSeconds) {
      _elapsedInPhase = 0;
      changed = true;
      _phase = _repetition >= repetitions
          ? IntervalPhase.complete
          : IntervalPhase.recovery;
    } else if (_phase == IntervalPhase.recovery &&
        _elapsedInPhase >= recoverySeconds) {
      _elapsedInPhase = 0;
      _repetition++;
      _phase = IntervalPhase.work;
      changed = true;
    }
    final current = state;
    return IntervalSessionState(
      phase: current.phase,
      repetition: current.repetition,
      totalRepetitions: current.totalRepetitions,
      secondsRemaining: current.secondsRemaining,
      phaseChanged: changed,
    );
  }
}
