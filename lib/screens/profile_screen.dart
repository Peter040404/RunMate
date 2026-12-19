import 'package:flutter/material.dart' hide Badge;
import '../models/user_profile.dart';
import '../models/run_record.dart';
import '../services/storage_service.dart';
import '../services/badge_service.dart';
import '../widgets/neon_card.dart';
import '../widgets/stat_chip.dart';
import '../models/goal_plan.dart';
import '../models/badge.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final StorageService storage = StorageService();
  final BadgeService badgeService = BadgeService();

  UserProfile profile = UserProfile.initial();
  List<RunRecord> runs = [];

  GoalPlan goalPlan = GoalPlan.initial();
  List<Badge> badges = [];

  @override
  void initState() {
    super.initState();
    loadProfileData();
  }

  Future<void> loadProfileData() async {
    final UserProfile loadedProfile = await storage.loadProfile();
    final List<RunRecord> loadedRuns = await storage.loadRuns();
    final GoalPlan loadedGoalPlan = await storage.loadGoalPlan();

    final List<Badge> calculatedBadges = badgeService.calculateBadges(
      runs: loadedRuns,
      goalPlan: loadedGoalPlan,
    );
    setState(() {
      profile = loadedProfile;
      runs = loadedRuns;

      goalPlan = loadedGoalPlan;
      badges = calculatedBadges;
    });
  }

  double get totalDistance {
    return runs.fold<double>(0.0, (sum, run) => sum + run.distanceKm);
  }

  double get totalCalories {
    return runs.fold<double>(0.0, (sum, run) => sum + run.calories);
  }

  @override
  Widget build(BuildContext context) {
    final badges = badgeService.calculateBadges(runs: runs, goalPlan: goalPlan);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 42,
                  backgroundColor: Colors.cyanAccent.withAlpha(38),
                  child: Text(
                    profile.name.isNotEmpty
                        ? profile.name[0].toUpperCase()
                        : 'R',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.cyanAccent,
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.emoji_events_outlined,
                    color: Colors.amberAccent,
                  ),
                  title: const Text('Achievements'),
                  subtitle: const Text(
                    'View your unlocked badges and progress',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    await Navigator.pushNamed(context, '/badges');
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  profile.name,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${profile.level} • ${profile.weightKg.toStringAsFixed(0)} kg',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              StatChip(
                title: 'Total Runs',
                value: '${runs.length}',
                icon: Icons.directions_run,
              ),
              StatChip(
                title: 'Distance',
                value: '${totalDistance.toStringAsFixed(1)} km',
                icon: Icons.social_distance,
              ),
              StatChip(
                title: 'Calories',
                value: totalCalories.toStringAsFixed(0),
                icon: Icons.local_fire_department,
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Achievements',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...badges.map((badge) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: NeonCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    badge.isUnlocked ? Icons.emoji_events : Icons.lock_outline,
                    color: badge.isUnlocked ? Colors.amber : Colors.white54,
                  ),
                  title: Text(badge.title),
                  subtitle: Text(badge.description),
                  trailing: Text(
                    badge.isUnlocked ? 'Unlocked' : 'Locked',
                    style: TextStyle(
                      color: badge.isUnlocked
                          ? Colors.greenAccent
                          : Colors.white54,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
