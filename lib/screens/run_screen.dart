import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';

import '../models/cadence_result.dart';
import '../models/run_record.dart';
import '../models/run_type.dart';
import '../models/run_session_plan.dart';
import '../models/user_profile.dart';
import '../models/active_run_draft.dart';
import '../models/run_split.dart';
import '../algorithms/pace_consistency_analyzer.dart';
import '../algorithms/pace_sample_accumulator.dart';
import '../algorithms/rule_based_recommendation_engine.dart';
import '../algorithms/weekly_goal_progress_calculator.dart';
import '../algorithms/running_energy_estimator.dart';
import '../algorithms/rolling_pace_estimator.dart';
import '../algorithms/interval_session_timer.dart';
import '../services/cadence_service.dart';
import '../services/storage_service.dart';
import 'summary_screen.dart';

class RunScreen extends StatefulWidget {
  final RunSessionPlan sessionPlan;
  final ActiveRunDraft? resumeDraft;

  const RunScreen({
    super.key,
    this.sessionPlan = const RunSessionPlan(
      runType: RunType.easy,
      targetDurationMinutes: 30,
    ),
    this.resumeDraft,
  });

  RunType get runType => sessionPlan.runType;

  @override
  State<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends State<RunScreen> with WidgetsBindingObserver {
  final StorageService storage = StorageService();
  final Uuid uuid = const Uuid();
  final FlutterTts flutterTts = FlutterTts();

  final CadenceService cadenceService = CadenceService();

  CadenceResult cadenceResult = CadenceResult.empty();

  bool voiceFeedbackEnabled = false;
  UserProfile profile = UserProfile.initial();

  Timer? timer;

  StreamSubscription<Position>? positionSubscription;

  int seconds = 0;

  bool isRunning = false;
  bool isTrackingReady = false;
  bool hasRunStarted = false;
  bool isStopping = false;
  bool isRetryingTracking = false;
  bool wasAutoPaused = false;
  String? trackingError;

  bool ttsReady = false;
  bool isSpeaking = false;

  Position? lastPosition;
  DateTime? lastPositionReceivedAt;

  double totalDistanceMeters = 0.0;

  int lastAnnouncedKm = 0;
  int lastAnnouncedMinuteBlock = 0;
  int lastCadenceWarningMinute = -5;

  final List<MapPoint> routePoints = [];
  final List<double> paceSamples = [];
  final List<RunSplit> splits = [];
  int nextSplitMetres = 1000;
  int splitStartSeconds = 0;
  int splitStartSteps = 0;
  int perceivedEffort = 0;
  final PaceSampleAccumulator paceSampleAccumulator = PaceSampleAccumulator();
  final RollingPaceEstimator rollingPaceEstimator = RollingPaceEstimator();
  double? rollingCurrentPace;
  DateTime? lastValidMovementAt;
  IntervalSessionTimer? intervalTimer;
  IntervalSessionState? intervalState;
  bool durationTargetAnnounced = false;
  bool distanceTargetAnnounced = false;

  static const PaceConsistencyAnalyzer paceConsistencyAnalyzer =
      PaceConsistencyAnalyzer();
  static const RuleBasedRecommendationEngine recommendationEngine =
      RuleBasedRecommendationEngine();
  static const WeeklyGoalProgressCalculator weeklyGoalCalculator =
      WeeklyGoalProgressCalculator();
  static const RunningEnergyEstimator energyEstimator =
      RunningEnergyEstimator();

  // =========================================================
  // CADENCE
  // =========================================================

  double get currentCadence => cadenceResult.currentCadence;

  double get averageCadence => cadenceResult.averageCadence;

  int get totalSteps => cadenceResult.totalSteps;

  void handleCadenceUpdate() {
    if (!mounted) {
      return;
    }

    setState(() {
      cadenceResult = cadenceService.resultNotifier.value;
    });
  }

  // =========================================================
  // INITIALIZATION
  // =========================================================

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.sessionPlan.hasIntervals) {
      intervalTimer = IntervalSessionTimer(
        workSeconds: widget.sessionPlan.workSeconds,
        recoverySeconds: widget.sessionPlan.recoverySeconds,
        repetitions: widget.sessionPlan.repetitions,
      );
      intervalState = intervalTimer!.state;
    }
    initializeRun();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      if (hasRunStarted && !isStopping) unawaited(saveDraft());
    }
  }

  Future<void> initializeRun() async {
    /*
     * Listen to cadence result.
     */
    cadenceService.resultNotifier.addListener(handleCadenceUpdate);

    final draft = widget.resumeDraft;
    if (draft != null) {
      seconds = draft.elapsedSeconds;
      totalDistanceMeters = draft.distanceMeters;
      routePoints.addAll(draft.routePoints);
      paceSamples.addAll(draft.paceSamples);
      splits.addAll(draft.splits);
      nextSplitMetres = (totalDistanceMeters ~/ 1000 + 1) * 1000;
      splitStartSeconds = splits.fold(0, (sum, split) => sum + split.durationSeconds);
    }

    try {
      profile = await storage.loadProfile();
      voiceFeedbackEnabled = false;
    } catch (error) {
      debugPrint('Unable to load voice feedback setting: $error');
      voiceFeedbackEnabled = false;
    }

    if (voiceFeedbackEnabled) {
      await initTts();
    }

    /*
     * Permission and GPS must be ready before the run clock and
     * cadence session begin. A denied permission must not create
     * elapsed time or sensor steps for a run that never started.
     */
    final bool gpsStarted = await startTracking();

    if (!gpsStarted || !mounted) {
      return;
    }

    await cadenceService.start();

    if (!mounted) {
      return;
    }

    setState(() {
      isRunning = true;
      isTrackingReady = true;
      hasRunStarted = true;
      trackingError = null;
    });

    startTimer();

    if (voiceFeedbackEnabled && ttsReady) {
      await speak(
        localizedVoice(
          'Run started. ${widget.runType.effortCue}',
          'Larian bermula. Kekalkan usaha yang terkawal.',
          '跑步开始。请保持稳定并量力而行。',
        ),
      );
    }
  }

  // =========================================================
  // TTS
  // =========================================================

  Future<void> initTts() async {
    try {
      final dynamic languageResult = await flutterTts.setLanguage(
        profile.voiceLanguage.locale,
      );

      await flutterTts.setSpeechRate(0.45);

      await flutterTts.setVolume(1.0);

      await flutterTts.setPitch(1.0);

      await flutterTts.awaitSpeakCompletion(true);

      ttsReady = languageResult == 1 || languageResult == true;

      debugPrint('TTS ready: $ttsReady');
    } catch (error, stackTrace) {
      ttsReady = false;

      debugPrint('TTS initialization failed: $error');

      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> speak(String text) async {
    if (!voiceFeedbackEnabled ||
        !ttsReady ||
        isSpeaking ||
        text.trim().isEmpty) {
      return;
    }

    isSpeaking = true;

    try {
      await flutterTts.stop();

      await flutterTts.speak(text);
    } catch (error, stackTrace) {
      debugPrint('TTS speaking failed: $error');

      debugPrintStack(stackTrace: stackTrace);

      ttsReady = false;
    } finally {
      isSpeaking = false;
    }
  }

  // =========================================================
  // TIMER
  // =========================================================

  void startTimer() {
    timer?.cancel();

    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !isRunning || isStopping) {
        return;
      }

      setState(() {
        seconds++;
        if (intervalTimer != null) {
          intervalState = intervalTimer!.tick();
        }
      });

      unawaited(checkVoiceAnnouncements());
      unawaited(checkPlanAnnouncements());
      if (seconds % 10 == 0) unawaited(saveDraft());
    });
  }

  Future<void> saveDraft() async {
    if (!hasRunStarted || isStopping) return;
    await storage.saveActiveRun(
      ActiveRunDraft(
        updatedAt: DateTime.now(),
        elapsedSeconds: seconds,
        distanceMeters: totalDistanceMeters,
        sessionPlan: widget.sessionPlan,
        routePoints: List<MapPoint>.from(routePoints),
        paceSamples: List<double>.from(paceSamples),
        splits: List<RunSplit>.from(splits),
      ),
    );
  }

  Future<void> checkPlanAnnouncements() async {
    if (!profile.voiceGoalUpdates) return;
    final IntervalSessionState? interval = intervalState;
    if (interval?.phaseChanged == true) {
      switch (interval!.phase) {
        case IntervalPhase.work:
          await speak(
            localizedVoice(
              'Work interval ${interval.repetition} of ${interval.totalRepetitions} started.',
              'Interval laju ${interval.repetition} daripada ${interval.totalRepetitions} bermula.',
              '第${interval.repetition}组快速跑开始，共${interval.totalRepetitions}组。',
            ),
          );
        case IntervalPhase.recovery:
          await speak(
            localizedVoice(
              'Recovery started. Keep moving easily.',
              'Pemulihan bermula. Terus bergerak dengan perlahan.',
              '恢复阶段开始，请轻松移动。',
            ),
          );
        case IntervalPhase.complete:
          await speak(
            localizedVoice(
              'Interval set complete. Continue with an easy cool down.',
              'Set interval selesai. Teruskan dengan penyejukan ringan.',
              '间歇训练完成，请继续轻松慢跑冷身。',
            ),
          );
      }
    }
    final plan = widget.sessionPlan;
    if (!durationTargetAnnounced &&
        plan.hasDurationTarget &&
        seconds >= plan.targetDurationMinutes * 60) {
      durationTargetAnnounced = true;
      await speak(
        localizedVoice(
          'Target duration completed.',
          'Sasaran tempoh telah dicapai.',
          '目标时间已完成。',
        ),
      );
    }
    if (!distanceTargetAnnounced &&
        plan.hasDistanceTarget &&
        distanceKm >= plan.targetDistanceKm) {
      distanceTargetAnnounced = true;
      await speak(
        localizedVoice(
          'Target distance completed.',
          'Sasaran jarak telah dicapai.',
          '目标距离已完成。',
        ),
      );
    }
  }

  // =========================================================
  // VOICE ANNOUNCEMENT
  // =========================================================

  Future<void> checkVoiceAnnouncements() async {
    if (!voiceFeedbackEnabled || !ttsReady || !isRunning) {
      return;
    }

    final int currentKm = distanceKm.floor();

    /*
     * Announce every completed KM.
     */
    if (profile.voiceDistanceUpdates &&
        currentKm > 0 &&
        currentKm > lastAnnouncedKm) {
      lastAnnouncedKm = currentKm;

      final pace = (currentPace ?? avgPace).toStringAsFixed(2);
      await speak(
        localizedVoice(
          'You have completed $currentKm kilometer. Your current pace is $pace minutes per kilometer. ${milestoneVoiceCue()}',
          'Anda telah melengkapkan $currentKm kilometer. Pace semasa ialah $pace minit setiap kilometer.',
          '你已完成$currentKm公里。目前配速是每公里$pace分钟。',
        ),
      );

      return;
    }

    final int currentMinute = seconds ~/ 60;
    if (profile.voiceCadenceAlerts &&
        currentMinute >= 2 &&
        currentCadence > 0 &&
        currentCadence < 140 &&
        widget.runType != RunType.interval &&
        currentMinute - lastCadenceWarningMinute >= 5) {
      lastCadenceWarningMinute = currentMinute;
      await speak(
        'Cadence update. Your current cadence is '
        '${currentCadence.toStringAsFixed(0)} steps per minute. '
        'Try comfortable, slightly shorter steps.',
      );
      return;
    }

    /*
     * Announce every 5 minutes.
     */
    final int currentMinuteBlock = seconds ~/ 300;

    if (profile.voiceTimeUpdates &&
        currentMinuteBlock > 0 &&
        currentMinuteBlock > lastAnnouncedMinuteBlock) {
      lastAnnouncedMinuteBlock = currentMinuteBlock;

      await speak(
        'Time update. '
        'You have been running for '
        '${formatTimeForSpeech(seconds)}.',
      );
    }
  }

  String milestoneVoiceCue() => switch (widget.runType) {
    RunType.easy => 'Keep the effort conversational and relaxed.',
    RunType.longSlowDistance =>
      'Stay patient and save energy for the later kilometres.',
    RunType.tempo => 'Hold a controlled, comfortably hard effort.',
    RunType.interval =>
      'Focus on controlled repetitions and use the recovery sections.',
  };

  // =========================================================
  // GPS TRACKING
  // =========================================================

  Future<bool> startTracking() async {
    try {
      await positionSubscription?.cancel();
      positionSubscription = null;

      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        setTrackingFailure('Location service is disabled.');
        showMessage('Please enable location service.');

        return false;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        setTrackingFailure('Location permission was denied.');
        showMessage('Location permission denied.');

        return false;
      }

      if (permission == LocationPermission.deniedForever) {
        setTrackingFailure('Location permission is permanently denied.');
        showMessage(
          'Location permission is permanently denied. '
          'Please enable it from device settings.',
        );

        return false;
      }

      if (!mounted) {
        return false;
      }

      final LocationSettings locationSettings = defaultTargetPlatform == TargetPlatform.android
          ? AndroidSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 5,
              intervalDuration: const Duration(seconds: 2),
              foregroundNotificationConfig: const ForegroundNotificationConfig(
                notificationTitle: 'RunMate is tracking your run',
                notificationText: 'Distance and pace tracking remain active while the screen is locked.',
                enableWakeLock: true,
                setOngoing: true,
              ),
            )
          : const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 5,
            );

      positionSubscription =
          Geolocator.getPositionStream(
            locationSettings: locationSettings,
          ).listen(
            handlePosition,
            onError: (Object error) {
              debugPrint('GPS stream error: $error');

              if (mounted) {
                setTrackingFailure('GPS data stream stopped unexpectedly.');
                cadenceService.pause();
                showMessage('Unable to receive GPS data.');
              }
            },
          );

      return true;
    } catch (error, stackTrace) {
      debugPrint('GPS initialization failed: $error');

      debugPrintStack(stackTrace: stackTrace);

      showMessage('Unable to start GPS tracking.');

      setTrackingFailure('Unable to start GPS tracking.');
      return false;
    }
  }

  void setTrackingFailure(String message) {
    if (!mounted) {
      return;
    }

    setState(() {
      trackingError = message;
      isTrackingReady = false;
      isRunning = false;
      rollingPaceEstimator.reset();
      rollingCurrentPace = null;
      lastValidMovementAt = null;
    });
  }

  Future<void> retryTracking() async {
    if (isRetryingTracking || isStopping) {
      return;
    }

    setState(() {
      isRetryingTracking = true;
      trackingError = null;
    });

    final bool started = await startTracking();
    if (!mounted) {
      return;
    }

    if (started && !hasRunStarted) {
      await cadenceService.start();
      if (!mounted) {
        return;
      }
    }

    setState(() {
      isRetryingTracking = false;
      if (started) {
        isTrackingReady = true;
        if (!hasRunStarted) {
          hasRunStarted = true;
          isRunning = true;
        }
        trackingError = null;
        lastPosition = null;
        lastPositionReceivedAt = null;
        paceSampleAccumulator.reset();
        rollingPaceEstimator.reset();
        rollingCurrentPace = null;
        lastValidMovementAt = null;
      }
    });

    if (started) {
      if (isRunning) {
        startTimer();
      }
      showMessage(
        hasRunStarted
            ? isRunning
                  ? 'GPS is ready. Run started.'
                  : 'GPS restored. Tap Resume when you are ready.'
            : 'GPS is ready.',
      );
    }
  }

  Future<void> openLocationHelp() async {
    final LocationPermission permission = await Geolocator.checkPermission();
    final bool opened = permission == LocationPermission.deniedForever
        ? await Geolocator.openAppSettings()
        : await Geolocator.openLocationSettings();
    if (!mounted) {
      return;
    }
    if (!opened) {
      showMessage('Unable to open location settings on this device.');
    }
  }

  void handlePosition(Position position) {
    if (!mounted || !isRunning || isStopping) {
      return;
    }

    /*
     * Ignore poor GPS points.
     */
    if (position.accuracy > 50) {
      debugPrint(
        'Ignored low-accuracy GPS point: '
        '${position.accuracy} metres',
      );

      return;
    }

    final MapPoint currentPoint = MapPoint(
      latitude: position.latitude,
      longitude: position.longitude,
    );
    final DateTime receivedAt = DateTime.now();

    /*
     * First GPS point.
     */
    if (lastPosition == null) {
      setState(() {
        routePoints.add(currentPoint);
      });

      lastPosition = position;
      lastPositionReceivedAt = receivedAt;

      return;
    }

    final double segmentDistance = Geolocator.distanceBetween(
      lastPosition!.latitude,
      lastPosition!.longitude,
      position.latitude,
      position.longitude,
    );

    /*
     * Ignore:
     *
     * < 1 m
     * > 100 m
     *
     * to reduce GPS noise/jumps.
     */
    final bool isValidSegment = segmentDistance >= 1 && segmentDistance <= 100;

    if (isValidSegment) {
      final DateTime? previousReceivedAt = lastPositionReceivedAt;
      if (previousReceivedAt != null) {
        final double elapsedSeconds =
            receivedAt.difference(previousReceivedAt).inMilliseconds / 1000;
        final double? paceSample = paceSampleAccumulator.addSegment(
          distanceMeters: segmentDistance,
          elapsedSeconds: elapsedSeconds,
        );
        if (paceSample != null) {
          paceSamples.add(paceSample);
        }
        rollingCurrentPace = rollingPaceEstimator.addSegment(
          distanceMeters: segmentDistance,
          elapsedSeconds: elapsedSeconds,
        );
        lastValidMovementAt = receivedAt;
      }

      setState(() {
        totalDistanceMeters += segmentDistance;

        routePoints.add(currentPoint);
      });
      recordCompletedSplits();

      // Only an accepted point becomes the next distance and pace baseline.
      // Rejected GPS jumps must not contaminate the following segment.
      lastPosition = position;
      lastPositionReceivedAt = receivedAt;
    } else {
      debugPrint(
        'Ignored GPS segment: '
        '${segmentDistance.toStringAsFixed(2)} metres',
      );
    }
  }

  void recordCompletedSplits() {
    while (totalDistanceMeters >= nextSplitMetres) {
      final splitSeconds = seconds - splitStartSeconds;
      if (splitSeconds <= 0) break;
      final splitSteps = (totalSteps - splitStartSteps).clamp(0, 1000000);
      final split = RunSplit(
        kilometre: nextSplitMetres ~/ 1000,
        durationSeconds: splitSeconds,
        paceMinPerKm: splitSeconds / 60,
        averageCadence: splitSteps * 60 / splitSeconds,
      );
      setState(() => splits.add(split));
      splitStartSeconds = seconds;
      splitStartSteps = totalSteps;
      nextSplitMetres += 1000;
    }
  }

  // =========================================================
  // PAUSE / RESUME
  // =========================================================

  void togglePause() {
    if (isStopping || !isTrackingReady) {
      return;
    }

    final bool shouldResume = !isRunning;

    setState(() {
      isRunning = shouldResume;
      wasAutoPaused = false;

      /*
       * Reset GPS reference point
       * when resuming.
       *
       * This prevents the app from
       * calculating distance between
       * the pause location and resume
       * location.
       */
      if (shouldResume) {
        lastPosition = null;
        lastPositionReceivedAt = null;
        paceSampleAccumulator.reset();
        rollingPaceEstimator.reset();
        rollingCurrentPace = null;
        lastValidMovementAt = null;
      }
    });

    /*
     * Cadence control is outside setState.
     */
    if (shouldResume) {
      cadenceService.resume();
    } else {
      cadenceService.pause();
    }

    if (voiceFeedbackEnabled && ttsReady) {
      unawaited(
        speak(
          shouldResume
              ? localizedVoice('Run resumed.', 'Larian disambung.', '继续跑步。')
              : localizedVoice('Run paused.', 'Larian dijeda.', '跑步已暂停。'),
        ),
      );
    }
  }

  // =========================================================
  // MESSAGE
  // =========================================================

  void showMessage(String text) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // =========================================================
  // TIME FORMAT
  // =========================================================

  String formatTime(int totalSeconds) {
    final int hours = totalSeconds ~/ 3600;

    final int minutes = (totalSeconds % 3600) ~/ 60;

    final int remainingSeconds = totalSeconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${remainingSeconds.toString().padLeft(2, '0')}';
    }

    return '${minutes.toString().padLeft(2, '0')}:'
        '${remainingSeconds.toString().padLeft(2, '0')}';
  }

  String formatTimeForSpeech(int totalSeconds) {
    final int hours = totalSeconds ~/ 3600;

    final int minutes = (totalSeconds % 3600) ~/ 60;

    final int remainingSeconds = totalSeconds % 60;

    if (hours > 0) {
      return '$hours hours, '
          '$minutes minutes, '
          'and $remainingSeconds seconds';
    }

    return '$minutes minutes and '
        '$remainingSeconds seconds';
  }

  String localizedVoice(String english, String malay, String chinese) =>
      switch (profile.voiceLanguage) {
        VoiceLanguage.english => english,
        VoiceLanguage.bahasaMelayu => malay,
        VoiceLanguage.chinese => chinese,
      };

  String sessionPlanStatusText() {
    final IntervalSessionState? interval = intervalState;
    if (interval != null) {
      if (interval.phase == IntervalPhase.complete) return 'Complete';
      final String phase = interval.phase == IntervalPhase.work
          ? 'WORK'
          : 'RECOVERY';
      return '$phase ${interval.repetition}/${interval.totalRepetitions} • '
          '${formatTime(interval.secondsRemaining)}';
    }
    final plan = widget.sessionPlan;
    final List<String> targets = [];
    if (plan.hasDurationTarget) {
      targets.add('${plan.targetDurationMinutes} min');
    }
    if (plan.hasDistanceTarget) {
      targets.add('${plan.targetDistanceKm.toStringAsFixed(1)} km');
    }
    if (plan.hasPaceTarget) {
      targets.add('${plan.targetPaceMinPerKm!.toStringAsFixed(1)} min/km');
    }
    return targets.join(' • ');
  }

  double get intervalProgress {
    final IntervalSessionState? interval = intervalState;
    if (interval == null || interval.phase == IntervalPhase.complete) return 1;
    final int total = interval.phase == IntervalPhase.work
        ? widget.sessionPlan.workSeconds
        : widget.sessionPlan.recoverySeconds;
    return total <= 0
        ? 0
        : (1 - interval.secondsRemaining / total).clamp(0.0, 1.0);
  }

  // =========================================================
  // RUNNING METRICS
  // =========================================================

  double get distanceKm {
    final double value = totalDistanceMeters / 1000;

    if (value.isNaN || value.isInfinite || value < 0) {
      return 0.0;
    }

    return value;
  }

  double get avgPace {
    if (distanceKm <= 0 || seconds <= 0) {
      return 0.0;
    }

    final double value = (seconds / 60.0) / distanceKm;

    if (value.isNaN || value.isInfinite || value < 0 || value > 60) {
      return 0.0;
    }

    return value;
  }

  double? get currentPace {
    final DateTime? lastMovement = lastValidMovementAt;
    if (!isRunning ||
        lastMovement == null ||
        DateTime.now().difference(lastMovement) > const Duration(seconds: 15)) {
      return null;
    }
    return rollingCurrentPace;
  }

  Widget buildLiveRouteMap() {
    final List<LatLng> points = routePoints
        .map((point) => LatLng(point.latitude, point.longitude))
        .toList(growable: false);
    return Container(
      height: 190,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.2)),
      ),
      child: points.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.gps_not_fixed, color: Colors.white54),
                  SizedBox(height: 8),
                  Text('Waiting for the first accurate GPS point'),
                ],
              ),
            )
          : FlutterMap(
              options: MapOptions(initialCenter: points.last, initialZoom: 16),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.runmate.app',
                ),
                if (points.length > 1)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: points,
                        strokeWidth: 5,
                        color: Colors.cyanAccent,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: points.first,
                      width: 36,
                      height: 36,
                      child: const Icon(
                        Icons.play_circle_fill,
                        color: Colors.greenAccent,
                        size: 30,
                      ),
                    ),
                    Marker(
                      point: points.last,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.my_location,
                        color: Colors.cyanAccent,
                        size: 30,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  double get calories {
    final double value = energyEstimator
        .estimate(bodyWeightKg: profile.weightKg, distanceKm: distanceKm)
        .calories;

    if (value.isNaN || value.isInfinite || value < 0) {
      return 0.0;
    }

    return value;
  }

  // =========================================================
  // STOP RUN
  // =========================================================

  Future<void> requestStopRun() async {
    if (isStopping || !hasRunStarted) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Finish and save this run?'),
        content: Text(
          'Your ${formatTime(seconds)} session and '
          '${distanceKm.toStringAsFixed(2)} km distance will be saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Running'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Finish & Save'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await stopRun();
    }
  }

  Future<void> handleBackRequest() async {
    if (isStopping) {
      return;
    }
    if (!hasRunStarted) {
      if (mounted) {
        Navigator.pop(context);
      }
      return;
    }

    final bool wasRunning = isRunning;
    if (wasRunning) {
      togglePause();
    }

    final String? choice = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave Run Tracking?'),
        content: const Text(
          'Your run is paused. You can continue it, finish and save it, '
          'or discard it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'continue'),
            child: const Text('Continue Run'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'discard'),
            child: const Text('Discard'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, 'save'),
            child: const Text('Save Run'),
          ),
        ],
      ),
    );

    if (!mounted) {
      return;
    }
    if (choice == 'save') {
      await stopRun();
    } else if (choice == 'discard') {
      await storage.clearActiveRun();
      if (!mounted) return;
      Navigator.pop(context);
    } else if (wasRunning && isTrackingReady) {
      togglePause();
    }
  }

  Future<void> stopRun() async {
    if (isStopping || !hasRunStarted) {
      return;
    }

    perceivedEffort = await askPerceivedEffort();
    if (!mounted) return;

    setState(() {
      isStopping = true;
      isRunning = false;
    });

    /*
     * Stop timer.
     */
    timer?.cancel();
    timer = null;

    /*
     * Stop GPS.
     */
    await positionSubscription?.cancel();

    positionSubscription = null;

    /*
     * IMPORTANT:
     *
     * Stop cadence BEFORE creating
     * RunRecord.
     *
     * This gives us the final cadence
     * result for the completed run.
     */
    await cadenceService.stop();

    final CadenceResult finalCadenceResult =
        cadenceService.resultNotifier.value;

    final paceConsistency = paceConsistencyAnalyzer.analyze(paceSamples);
    WeeklyGoalProgress weeklyProgress;
    try {
      final goalPlan = await storage.loadGoalPlan();
      final existingRuns = await storage.loadRuns();
      weeklyProgress = weeklyGoalCalculator.calculate(
        runs: existingRuns,
        goal: goalPlan,
        now: DateTime.now(),
        pendingDistanceKm: distanceKm,
        pendingCalories: calories,
        pendingRunCount: 1,
      );
    } catch (error) {
      debugPrint('Unable to calculate weekly goal progress: $error');
      weeklyProgress = const WeeklyGoalProgress(
        distanceKm: 0,
        calories: 0,
        runCount: 0,
        distanceProgress: -1,
        caloriesProgress: -1,
        runProgress: -1,
      );
    }
    final structuredRecommendations = recommendationEngine.generate(
      RecommendationInput(
        averageCadence: finalCadenceResult.averageCadence,
        paceConsistency: paceConsistency.classification,
        distanceKm: distanceKm,
        weeklyDistanceProgress: weeklyProgress.distanceProgress,
        weeklyCaloriesProgress: weeklyProgress.caloriesProgress,
        weeklyRunProgress: weeklyProgress.runProgress,
        runType: widget.runType,
      ),
    );

    debugPrint(
      'Final steps: '
      '${finalCadenceResult.totalSteps}',
    );

    debugPrint(
      'Final average cadence: '
      '${finalCadenceResult.averageCadence}',
    );

    /*
     * Stop voice.
     */
    if (voiceFeedbackEnabled && ttsReady) {
      try {
        await flutterTts.stop();
      } catch (error) {
        debugPrint('TTS stop failed: $error');
      }
    }

    /*
     * Create final RunRecord.
     */
    final RunRecord record = RunRecord(
      id: uuid.v4(),
      date: DateTime.now(),
      durationSeconds: seconds,
      distanceKm: distanceKm,
      calories: calories,
      bodyWeightKgUsed: profile.weightKg,
      heightCmUsed: profile.heightCm,
      runType: widget.runType,
      sessionPlan: widget.sessionPlan,
      avgPaceMinPerKm: avgPace,

      /*
       * REAL cadence result from
       * accelerometer algorithm.
       */
      avgCadence: finalCadenceResult.averageCadence,
      totalSteps: finalCadenceResult.totalSteps,

      routePoints: List<MapPoint>.from(routePoints),
      paceSamples: List<double>.from(paceSamples),
      splits: List<RunSplit>.from(splits),
      perceivedEffort: perceivedEffort,
      paceConsistency: paceConsistency,
      recommendations: structuredRecommendations,
    );

    try {
      await storage.addRun(record);
      await storage.clearActiveRun();
    } catch (error, stackTrace) {
      debugPrint('Saving run failed: $error');

      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        setState(() {
          isStopping = false;
        });

        showMessage('Unable to save this run.');
      }

      return;
    }

    if (!mounted) {
      return;
    }

    await Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => SummaryScreen(record: record)),
    );
  }

  Future<int> askPerceivedEffort() async {
    int selected = perceivedEffort > 0 ? perceivedEffort : 5;
    final result = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('How hard was this run?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('RPE $selected / 10'),
              Slider(
                value: selected.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                onChanged: (value) =>
                    setDialogState(() => selected = value.round()),
              ),
              const Text(
                '1 = very easy • 10 = maximum effort',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: const Text('Save Effort'),
            ),
          ],
        ),
      ),
    );
    return result ?? selected;
  }

  // =========================================================
  // DISPOSE
  // =========================================================

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();

    positionSubscription?.cancel();

    cadenceService.resultNotifier.removeListener(handleCadenceUpdate);

    unawaited(cadenceService.dispose());

    if (voiceFeedbackEnabled) {
      unawaited(flutterTts.stop());
    }

    super.dispose();
  }

  // =========================================================
  // UI
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final String voiceStatus = !voiceFeedbackEnabled
        ? 'Voice feedback disabled in Settings'
        : ttsReady
        ? 'Voice updates: every 1 km and 5 minutes'
        : 'Voice coach unavailable';

    final String currentCadenceText = currentCadence <= 0
        ? '--'
        : currentCadence.round().toString();

    final String averageCadenceText = averageCadence <= 0
        ? '--'
        : averageCadence.round().toString();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          unawaited(handleBackRequest());
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.runType.label),
          centerTitle: true,
          leading: IconButton(
            onPressed: isStopping ? null : handleBackRequest,
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: ListView(
              children: [
                const SizedBox(height: 10),

                Icon(
                  Icons.directions_run,
                  size: 80,
                  color: isTrackingReady ? Colors.cyanAccent : Colors.white54,
                ),

                const SizedBox(height: 20),

                Text(
                  formatTime(seconds),
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),
                Text(
                  widget.runType.purpose,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.cyanAccent),
                ),

                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.tune, color: Colors.cyanAccent),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Session Plan',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            Text(sessionPlanStatusText()),
                          ],
                        ),
                        if (intervalState != null) ...[
                          const SizedBox(height: 10),
                          LinearProgressIndicator(
                            value: intervalProgress,
                            minHeight: 7,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  '${distanceKm.toStringAsFixed(2)} km',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  'Current Pace: '
                  '${currentPace?.toStringAsFixed(2) ?? '--'} min/km',
                  style: const TextStyle(fontSize: 18),
                ),

                const SizedBox(height: 6),

                Text(
                  'Average Pace: ${avgPace.toStringAsFixed(2)} min/km',
                  style: const TextStyle(fontSize: 18),
                ),

                const SizedBox(height: 6),

                Text(
                  'Calories: '
                  '${calories.toStringAsFixed(0)} '
                  'kcal',
                  style: const TextStyle(fontSize: 18),
                ),

                const SizedBox(height: 6),

                Text(
                  'Current Cadence: '
                  '$currentCadenceText spm',
                  style: const TextStyle(fontSize: 18),
                ),

                const SizedBox(height: 6),

                Text(
                  'Average Cadence: '
                  '$averageCadenceText spm',
                  style: const TextStyle(fontSize: 18),
                ),

                const SizedBox(height: 6),

                Text(
                  'Steps: $totalSteps',
                  style: const TextStyle(fontSize: 18),
                ),

                const SizedBox(height: 8),

                Text(
                  cadenceResult.sensorActive
                      ? 'Motion sensor active'
                      : isRunning
                      ? 'Motion sensor unavailable'
                      : 'Motion sensor paused',
                  style: TextStyle(
                    color: cadenceResult.sensorActive
                        ? Colors.greenAccent
                        : Colors.orangeAccent,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 14),

                Text(
                  trackingError != null
                      ? trackingError!
                      : wasAutoPaused
                      ? 'Run auto-paused while the app was in background'
                      : isTrackingReady
                      ? isRunning
                            ? 'GPS tracking active'
                            : 'Run paused'
                      : 'Preparing GPS...',
                  style: TextStyle(
                    color: isTrackingReady
                        ? isRunning
                              ? Colors.greenAccent
                              : Colors.orangeAccent
                        : Colors.orangeAccent,
                  ),
                ),

                if (!isTrackingReady) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: isRetryingTracking ? null : retryTracking,
                        icon: isRetryingTracking
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh),
                        label: const Text('Retry GPS'),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: openLocationHelp,
                        child: const Text('Location Settings'),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 8),

                Text(
                  voiceStatus,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: Colors.white70),
                ),

                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Live Route',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '${routePoints.length} GPS points',
                      style: const TextStyle(color: Colors.white60),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                buildLiveRouteMap(),

                const SizedBox(height: 24),

                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isStopping || !isTrackingReady
                            ? null
                            : togglePause,
                        child: Text(isRunning ? 'Pause' : 'Resume'),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: ElevatedButton(
                        onPressed: isStopping || !hasRunStarted
                            ? null
                            : requestStopRun,
                        child: isStopping
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Stop Run'),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
