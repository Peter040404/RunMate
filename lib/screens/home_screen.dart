import 'package:flutter/material.dart';
import '../models/run_record.dart';
import '../models/goal_plan.dart';
import '../models/user_profile.dart';
import '../models/run_type.dart';
import '../models/run_session_plan.dart';
import '../models/active_run_draft.dart';
import '../services/storage_service.dart';
import '../services/ai_service.dart';
import '../services/beginner_tip_service.dart';
import '../services/theme_preference_service.dart';
import '../theme/runmate_themes.dart';
import '../widgets/action_tile.dart';
import '../widgets/beginner_tip_card.dart';
import '../widgets/information_card.dart';
import 'run_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final StorageService storage = StorageService();
  final AIService aiService = AIService();
  final BeginnerTipService tipService = BeginnerTipService();
  final ThemePreferenceService themePreference =
      ThemePreferenceService.instance;

  String dailyTip = "";
  List<RunRecord> runs = [];
  GoalPlan goalPlan = GoalPlan.initial();
  UserProfile profile = UserProfile.initial();
  String recommendation = '';
  ActiveRunDraft? activeRun;

  String timeAdvice = "Best time: Morning 6–8AM or Evening 6–8PM";
  String recoveryAdvice = "Rest at least 24 hours after long run";
  String goalAdvice = "Start with 5km/week then increase gradually";
  String warmUpTips = "Do 5–10 minutes light jog + stretching";

  @override
  void initState() {
    super.initState();
    dailyTip = tipService.getRandomTip();
    loadData();
  }

  Future<void> loadData() async {
    final loadedRuns = await storage.loadRuns();
    final loadedGoal = await storage.loadGoalPlan();
    final loadedProfile = await storage.loadProfile();
    final loadedActiveRun = await storage.loadActiveRun();

    if (!mounted) return;
    setState(() {
      runs = loadedRuns;
      goalPlan = loadedGoal;
      profile = loadedProfile;
      activeRun = loadedActiveRun;
      recommendation = aiService.getRecommendation(
        runs: runs,
        goalPlan: goalPlan,
        profile: profile,
      );
    });
  }

  Future<void> resumeActiveRun() async {
    final draft = activeRun;
    if (draft == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            RunScreen(sessionPlan: draft.sessionPlan, resumeDraft: draft),
      ),
    );
    await loadData();
  }

  double get totalDistance {
    return runs.fold<double>(0.0, (sum, run) => sum + run.distanceKm);
  }

  RunRecord? get latestRun {
    if (runs.isEmpty) return null;
    return runs.last;
  }

  Future<void> chooseAndStartRun() async {
    final RunType? selected = await showModalBottomSheet<RunType>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose today\'s run',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'RunMate adjusts coaching and post-run interpretation to the session purpose.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 12),
              ...RunType.values.map(
                (type) => Card(
                  child: ListTile(
                    leading: Icon(switch (type) {
                      RunType.easy => Icons.sentiment_satisfied_alt,
                      RunType.longSlowDistance => Icons.route,
                      RunType.tempo => Icons.speed,
                      RunType.interval => Icons.repeat,
                    }),
                    title: Text(type.label),
                    subtitle: Text(type.purpose),
                    trailing: const Icon(Icons.arrow_forward),
                    onTap: () => Navigator.pop(sheetContext, type),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;
    final RunSessionPlan? plan = await configureSession(selected);
    if (plan == null || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RunScreen(sessionPlan: plan)),
    );
    await loadData();
  }

  Future<RunSessionPlan?> configureSession(RunType type) async {
    final defaults = RunSessionPlan.defaults(type);
    final duration = TextEditingController(
      text: '${defaults.targetDurationMinutes}',
    );
    final distance = TextEditingController(
      text: defaults.targetDistanceKm > 0
          ? defaults.targetDistanceKm.toStringAsFixed(0)
          : '',
    );
    final pace = TextEditingController(
      text: defaults.targetPaceMinPerKm?.toStringAsFixed(1) ?? '',
    );
    final work = TextEditingController(text: '${defaults.workSeconds}');
    final recovery = TextEditingController(text: '${defaults.recoverySeconds}');
    final repeats = TextEditingController(text: '${defaults.repetitions}');
    final result = await showDialog<RunSessionPlan>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${type.shortLabel} Session Plan'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (type != RunType.interval)
                TextField(
                  controller: duration,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Target duration (minutes)',
                  ),
                ),
              if (type == RunType.longSlowDistance) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: distance,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Target distance (km)',
                  ),
                ),
              ],
              if (type == RunType.tempo) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: pace,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Target pace (min/km)',
                  ),
                ),
              ],
              if (type == RunType.interval) ...[
                TextField(
                  controller: work,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Work interval (seconds)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: recovery,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Recovery interval (seconds)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: repeats,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Repetitions'),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final plan = RunSessionPlan(
                runType: type,
                targetDurationMinutes: int.tryParse(duration.text) ?? 0,
                targetDistanceKm: double.tryParse(distance.text) ?? 0,
                targetPaceMinPerKm: double.tryParse(pace.text),
                workSeconds: int.tryParse(work.text) ?? 0,
                recoverySeconds: int.tryParse(recovery.text) ?? 0,
                repetitions: int.tryParse(repeats.text) ?? 0,
              );
              if ((type == RunType.interval && !plan.hasIntervals) ||
                  (type != RunType.interval &&
                      plan.targetDurationMinutes <= 0)) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('Enter valid session targets.')),
                );
                return;
              }
              Navigator.pop(dialogContext, plan);
            },
            child: const Text('Start Plan'),
          ),
        ],
      ),
    );
    duration.dispose();
    distance.dispose();
    pace.dispose();
    work.dispose();
    recovery.dispose();
    repeats.dispose();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final currentTheme = Theme.of(context);
    return ValueListenableBuilder<bool>(
      valueListenable: themePreference.healthyMode,
      builder: (context, healthyMode, _) => Theme(
        data: healthyMode ? RunMateThemes.healthyHome() : currentTheme,
        child: Builder(
          builder: (themedContext) => buildHome(themedContext, healthyMode),
        ),
      ),
    );
  }

  Widget buildHome(BuildContext context, bool healthyMode) {
    final colors = Theme.of(context).colorScheme;
    final String lastRunText = latestRun == null
        ? 'No runs yet'
        : '${latestRun!.distanceKm.toStringAsFixed(2)} km • ${latestRun!.avgPaceMinPerKm.toStringAsFixed(2)} min/km';

    return Scaffold(
      appBar: AppBar(
        title: const Text('RunMate'),
        actions: [
          IconButton.filledTonal(
            tooltip: healthyMode
                ? 'Switch to dark theme'
                : 'Switch to healthy light theme',
            onPressed: themePreference.toggle,
            icon: Icon(
              healthyMode ? Icons.dark_mode_outlined : Icons.eco_outlined,
            ),
          ),
          IconButton(
            onPressed: () async {
              await Navigator.pushNamed(context, '/profile');
              loadData();
            },
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            onPressed: () async {
              await Navigator.pushNamed(context, '/settings');
              loadData();
            },
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadData,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            BeginnerTipCard(tip: dailyTip),
            const SizedBox(height: 20),

            InformationCard(
              timeAdvice: timeAdvice,
              recoveryAdvice: recoveryAdvice,
              goalAdvice: goalAdvice,
              warmUpTips: warmUpTips,
            ),
            const SizedBox(height: 20),

            const Text(
              'Ready to Run?',
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Track. Improve. Achieve.',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  colors: [Color(0xFF00F5A0), Color(0xFF00D9F5)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.cyanAccent.withAlpha(64),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Last Run',
                    style: TextStyle(color: Colors.black87),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    lastRunText,
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Total Distance: ${totalDistance.toStringAsFixed(2)} km',
                    style: const TextStyle(color: Colors.black87),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            if (activeRun != null) ...[
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.restore,
                    color: Colors.orangeAccent,
                  ),
                  title: const Text('Unfinished Run Found'),
                  subtitle: Text(
                    '${activeRun!.sessionPlan.runType.shortLabel} • '
                    '${Duration(seconds: activeRun!.elapsedSeconds).inMinutes} min • '
                    '${(activeRun!.distanceMeters / 1000).toStringAsFixed(2)} km',
                  ),
                  trailing: FilledButton(
                    onPressed: resumeActiveRun,
                    child: const Text('Resume'),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            InkWell(
              onTap: () async {
                await chooseAndStartRun();
              },
              borderRadius: BorderRadius.circular(32),
              child: Container(
                height: 62,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00F5A0), Color(0xFF00D9F5)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.greenAccent.withAlpha(64),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: const Center(
                  child: Text(
                    'START RUN',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colors.primary.withAlpha(71)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome, color: colors.primary, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Your AI Insight',
                        style: TextStyle(
                          color: colors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(recommendation),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Text(
              'Quick Actions',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                ActionTile(
                  icon: Icons.analytics,
                  title: 'Analytics',
                  onTap: () async {
                    await Navigator.pushNamed(context, '/analytics');
                    loadData();
                  },
                ),
                const SizedBox(width: 12),
                ActionTile(
                  icon: Icons.smart_toy,
                  title: 'AI Coach',
                  onTap: () async {
                    await Navigator.pushNamed(context, '/ai');
                    loadData();
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                ActionTile(
                  icon: Icons.explore,
                  title: 'Running Places',
                  onTap: () async {
                    await Navigator.pushNamed(context, '/places');
                    loadData();
                  },
                ),
                const SizedBox(width: 12),
                ActionTile(
                  icon: Icons.favorite_outline,
                  title: 'Recovery',
                  onTap: () async {
                    await Navigator.pushNamed(context, '/recovery');
                    loadData();
                  },
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                ActionTile(
                  icon: Icons.flag,
                  title: 'Goals',
                  onTap: () async {
                    await Navigator.pushNamed(context, '/goals');
                    loadData();
                  },
                ),
                const SizedBox(width: 12),
                ActionTile(
                  icon: Icons.history,
                  title: 'History',
                  onTap: () async {
                    await Navigator.pushNamed(context, '/history');
                    loadData();
                  },
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                ActionTile(
                  icon: Icons.calendar_month,
                  title: 'Training Plan',
                  onTap: () async {
                    await Navigator.pushNamed(context, '/training-plan');
                    loadData();
                  },
                ),
                const SizedBox(width: 12),
                ActionTile(
                  icon: Icons.emoji_events_outlined,
                  title: 'Personal Bests',
                  onTap: () async {
                    await Navigator.pushNamed(context, '/personal-bests');
                    loadData();
                  },
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                ActionTile(
                  icon: Icons.cloud_sync,
                  title: 'Cloud Account',
                  onTap: () async {
                    await Navigator.pushNamed(context, '/account');
                    loadData();
                  },
                ),
                const SizedBox(width: 12),
                ActionTile(
                  icon: Icons.groups,
                  title: 'Community',
                  onTap: () async {
                    await Navigator.pushNamed(context, '/community');
                    loadData();
                  },
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                ActionTile(
                  icon: Icons.person,
                  title: 'Profile',
                  onTap: () async {
                    await Navigator.pushNamed(context, '/profile');
                    loadData();
                  },
                ),
                const SizedBox(width: 12),
                ActionTile(
                  icon: Icons.workspace_premium,
                  title: 'Badges',
                  onTap: () async {
                    await Navigator.pushNamed(context, '/badges');
                    loadData();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
