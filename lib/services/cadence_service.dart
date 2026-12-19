import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../models/cadence_result.dart';
import '../algorithms/step_detection_algorithm.dart';

class CadenceService {
  StreamSubscription<UserAccelerometerEvent>? _subscription;

  final ValueNotifier<CadenceResult> resultNotifier =
      ValueNotifier<CadenceResult>(CadenceResult.empty());

  /*
   * 使用最近 15 秒的 step timestamps
   * 计算 current cadence。
   */
  static const Duration _cadenceWindow = Duration(seconds: 15);

  final StepDetectionAlgorithm _stepDetector = StepDetectionAlgorithm();

  final List<DateTime> _recentStepTimes = [];

  int _totalSteps = 0;

  // =========================================================
  // ACTIVE TIME MANAGEMENT
  // =========================================================

  /*
   * 这个变量记录当前 active running segment
   * 是什么时候开始的。
   *
   * Pause 时会停止。
   */
  DateTime? _activeSegmentStart;

  /*
   * 所有已经完成的 active running duration。
   *
   * Pause duration 不会加进去。
   */
  Duration _accumulatedActiveDuration = Duration.zero;

  bool _isTracking = false;

  // =========================================================
  // GETTERS
  // =========================================================

  int get totalSteps => _totalSteps;

  double get currentCadence => resultNotifier.value.currentCadence;

  double get averageCadence => resultNotifier.value.averageCadence;

  bool get isTracking => _isTracking;

  Duration get activeDuration {
    Duration duration = _accumulatedActiveDuration;

    /*
     * 如果当前正在跑，
     * 加上当前 active segment。
     */
    if (_isTracking && _activeSegmentStart != null) {
      duration += DateTime.now().difference(_activeSegmentStart!);
    }

    return duration;
  }

  // =========================================================
  // START
  // =========================================================

  Future<void> start() async {
    /*
     * 防止重复 start。
     */
    if (_isTracking) {
      return;
    }

    /*
     * 如果之前有旧 subscription，
     * 先清掉。
     */
    await _subscription?.cancel();
    _subscription = null;

    reset();

    _isTracking = true;

    _activeSegmentStart = DateTime.now();

    try {
      _subscription =
          userAccelerometerEventStream(
            samplingPeriod: const Duration(milliseconds: 50),
          ).listen(
            _handleAccelerometerEvent,
            onError: (Object error, StackTrace stackTrace) {
              debugPrint('Cadence sensor error: $error');

              debugPrintStack(stackTrace: stackTrace);

              _finishCurrentActiveSegment();

              _isTracking = false;

              _publishResult();
            },
            cancelOnError: false,
          );

      _publishResult();
    } catch (error, stackTrace) {
      debugPrint('Unable to start cadence sensor: $error');

      debugPrintStack(stackTrace: stackTrace);

      _finishCurrentActiveSegment();

      _isTracking = false;

      _publishResult();
    }
  }

  // =========================================================
  // ACCELEROMETER
  // =========================================================

  void _handleAccelerometerEvent(UserAccelerometerEvent event) {
    if (!_isTracking) {
      return;
    }

    final DateTime now = DateTime.now();
    final bool detected = _stepDetector.processSample(
      x: event.x,
      y: event.y,
      z: event.z,
      timestamp: now,
    );

    if (detected) {
      _registerStep(now);
    }
  }

  // =========================================================
  // STEP DETECTION
  // =========================================================

  void _registerStep(DateTime time) {
    _totalSteps++;

    _recentStepTimes.add(time);

    _removeOldStepTimes(time);

    _publishResult();
  }

  void _removeOldStepTimes(DateTime now) {
    final DateTime windowStart = now.subtract(_cadenceWindow);

    _recentStepTimes.removeWhere((stepTime) => stepTime.isBefore(windowStart));
  }

  // =========================================================
  // CURRENT CADENCE
  // =========================================================

  double _calculateCurrentCadence() {
    /*
     * 至少需要 2 个 steps 才有 interval。
     */
    if (_recentStepTimes.length < 2) {
      return 0;
    }

    final DateTime first = _recentStepTimes.first;

    final DateTime last = _recentStepTimes.last;

    final double durationSeconds =
        last.difference(first).inMilliseconds / 1000.0;

    if (durationSeconds <= 0) {
      return 0;
    }

    /*
     * N 个 steps 之间有 N - 1 个 intervals。
     */
    final int stepIntervals = _recentStepTimes.length - 1;

    final double cadence = (stepIntervals / durationSeconds) * 60;

    return _sanitizeCadence(cadence);
  }

  // =========================================================
  // AVERAGE CADENCE
  // =========================================================

  double _calculateAverageCadence() {
    if (_totalSteps < 2) {
      return 0;
    }

    final double durationMinutes = activeDuration.inMilliseconds / 60000.0;

    if (durationMinutes <= 0) {
      return 0;
    }

    /*
     * Average Cadence:
     *
     * total steps
     * ----------------
     * active minutes
     */
    final double cadence = _totalSteps / durationMinutes;

    return _sanitizeCadence(cadence);
  }

  // =========================================================
  // SANITIZE
  // =========================================================

  double _sanitizeCadence(double cadence) {
    if (cadence.isNaN || cadence.isInfinite || cadence < 0) {
      return 0;
    }

    /*
     * 过滤明显不合理的 sensor result。
     *
     * 这是 engineering validation range，
     * 不是 medical standard。
     */
    if (cadence < 50 || cadence > 240) {
      return 0;
    }

    return cadence;
  }

  // =========================================================
  // RESULT
  // =========================================================

  void _publishResult() {
    final DateTime now = DateTime.now();

    _removeOldStepTimes(now);

    resultNotifier.value = CadenceResult(
      totalSteps: _totalSteps,
      currentCadence: _isTracking ? _calculateCurrentCadence() : 0,
      averageCadence: _calculateAverageCadence(),
      sensorActive: _isTracking,
    );
  }

  // =========================================================
  // ACTIVE SEGMENT
  // =========================================================

  void _finishCurrentActiveSegment() {
    if (_activeSegmentStart == null) {
      return;
    }

    _accumulatedActiveDuration += DateTime.now().difference(
      _activeSegmentStart!,
    );

    _activeSegmentStart = null;
  }

  // =========================================================
  // PAUSE
  // =========================================================

  void pause() {
    if (!_isTracking) {
      return;
    }

    /*
     * 先把当前 running segment
     * 加进 active duration。
     */
    _finishCurrentActiveSegment();

    _isTracking = false;

    /*
     * Current cadence pause 后归零。
     *
     * 但是 totalSteps 和
     * accumulatedActiveDuration 都保留。
     */
    _recentStepTimes.clear();

    _stepDetector.resetSignal();

    _publishResult();
  }

  // =========================================================
  // RESUME
  // =========================================================

  void resume() {
    /*
     * 如果 subscription 根本不存在，
     * 代表 sensor 已经 stop/dispose。
     *
     * 正常 pause/resume 不应该发生这种情况。
     */
    if (_subscription == null) {
      debugPrint(
        'Cannot resume cadence: '
        'sensor subscription is not active.',
      );

      return;
    }

    if (_isTracking) {
      return;
    }

    _isTracking = true;

    /*
     * 开始新的 active segment。
     */
    _activeSegmentStart = DateTime.now();

    /*
     * 清掉 recent cadence window，
     * 避免 pause 前后两个 step
     * 被放在同一个 cadence window。
     */
    _recentStepTimes.clear();

    _stepDetector.resetSignal();

    _publishResult();
  }

  // =========================================================
  // STOP
  // =========================================================

  Future<void> stop() async {
    /*
     * 如果正在 tracking，
     * 先保存最后一个 active segment。
     */
    if (_isTracking) {
      _finishCurrentActiveSegment();
    }

    _isTracking = false;

    /*
     * 这里先 publish，
     * averageCadence 会使用
     * 已累积好的 active duration。
     */
    _publishResult();

    await _subscription?.cancel();

    _subscription = null;
  }

  // =========================================================
  // RESET
  // =========================================================

  void reset() {
    _totalSteps = 0;

    _stepDetector.reset();

    _recentStepTimes.clear();

    _activeSegmentStart = null;

    _accumulatedActiveDuration = Duration.zero;

    _isTracking = false;

    resultNotifier.value = CadenceResult.empty();
  }

  // =========================================================
  // DISPOSE
  // =========================================================

  Future<void> dispose() async {
    if (_isTracking) {
      _finishCurrentActiveSegment();
    }

    _isTracking = false;

    await _subscription?.cancel();

    _subscription = null;

    resultNotifier.dispose();
  }
}
