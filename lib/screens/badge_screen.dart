import 'package:flutter/material.dart' hide Badge;

import '../models/badge.dart';
import '../models/goal_plan.dart';
import '../models/run_record.dart';
import '../services/badge_service.dart';
import '../services/storage_service.dart';
import '../widgets/badge_card.dart';

class BadgeScreen extends StatefulWidget {
  const BadgeScreen({super.key});

  @override
  State<BadgeScreen> createState() => _BadgeScreenState();
}

class _BadgeScreenState extends State<BadgeScreen> {
  final StorageService storage = StorageService();
  final BadgeService badgeService = BadgeService();

  List<RunRecord> runs = [];
  GoalPlan goalPlan = GoalPlan.initial();
  List<Badge> allBadges = [];

  BadgeCategory? selectedCategory;

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadBadges();
  }

  Future<void> loadBadges() async {
    try {
      final List<RunRecord> loadedRuns = await storage.loadRuns();

      final GoalPlan loadedGoal = await storage.loadGoalPlan();

      final List<Badge> calculatedBadges = badgeService.calculateBadges(
        runs: loadedRuns,
        goalPlan: loadedGoal,
      );

      calculatedBadges.sort((a, b) {
        if (a.isUnlocked == b.isUnlocked) {
          return a.title.compareTo(b.title);
        }

        return a.isUnlocked ? -1 : 1;
      });

      if (!mounted) return;

      setState(() {
        runs = loadedRuns;
        goalPlan = loadedGoal;
        allBadges = calculatedBadges;
        isLoading = false;
      });
    } catch (error, stackTrace) {
      debugPrint('Unable to load badges: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load achievements.')),
      );
    }
  }

  List<Badge> get visibleBadges {
    final BadgeCategory? category = selectedCategory;

    if (category == null) {
      return allBadges;
    }

    return allBadges.where((badge) => badge.category == category).toList();
  }

  int get unlockedCount {
    return allBadges.where((badge) => badge.isUnlocked).length;
  }

  double get completionProgress {
    if (allBadges.isEmpty) return 0;

    return unlockedCount / allBadges.length;
  }

  String categoryLabel(BadgeCategory category) {
    switch (category) {
      case BadgeCategory.beginner:
        return 'Beginner';

      case BadgeCategory.distance:
        return 'Distance';

      case BadgeCategory.calories:
        return 'Calories';

      case BadgeCategory.pace:
        return 'Pace';

      case BadgeCategory.cadence:
        return 'Cadence';

      case BadgeCategory.goal:
        return 'Goal';

      case BadgeCategory.consistency:
        return 'Consistency';
    }
  }

  IconData categoryIcon(BadgeCategory category) {
    switch (category) {
      case BadgeCategory.beginner:
        return Icons.emoji_people;

      case BadgeCategory.distance:
        return Icons.social_distance;

      case BadgeCategory.calories:
        return Icons.local_fire_department;

      case BadgeCategory.pace:
        return Icons.speed;

      case BadgeCategory.cadence:
        return Icons.directions_walk;

      case BadgeCategory.goal:
        return Icons.flag;

      case BadgeCategory.consistency:
        return Icons.calendar_month;
    }
  }

  Widget buildSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF00F5A0), Color(0xFF00D9F5)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.cyanAccent.withValues(alpha: 0.22),
            blurRadius: 20,
          ),
        ],
      ),
      child: Column(
        children: [
          const Icon(Icons.emoji_events, color: Colors.black, size: 48),

          const SizedBox(height: 10),

          const Text(
            'Achievements',
            style: TextStyle(
              color: Colors.black,
              fontSize: 27,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            '$unlockedCount / ${allBadges.length} badges unlocked',
            style: const TextStyle(color: Colors.black87, fontSize: 16),
          ),

          const SizedBox(height: 18),

          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LinearProgressIndicator(
              value: completionProgress,
              minHeight: 14,
              backgroundColor: Colors.white54,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.black87),
            ),
          ),

          const SizedBox(height: 10),

          Text(
            '${(completionProgress * 100).toStringAsFixed(0)}% completed',
            style: const TextStyle(
              color: Colors.black87,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildCategoryFilter() {
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('All'),
              avatar: const Icon(Icons.apps, size: 18),
              selected: selectedCategory == null,
              onSelected: (_) {
                setState(() {
                  selectedCategory = null;
                });
              },
            ),
          ),

          ...BadgeCategory.values.map((category) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(categoryLabel(category)),
                avatar: Icon(categoryIcon(category), size: 18),
                selected: selectedCategory == category,
                onSelected: (_) {
                  setState(() {
                    selectedCategory = category;
                  });
                },
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget buildEmptyState() {
    return const Padding(
      padding: EdgeInsets.only(top: 70),
      child: Column(
        children: [
          Icon(Icons.emoji_events_outlined, size: 65, color: Colors.white38),
          SizedBox(height: 15),
          Text(
            'No badges found in this category.',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Achievement Badges'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Refresh achievements',
            onPressed: loadBadges,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadBadges,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            buildSummaryCard(),

            const SizedBox(height: 22),

            const Text(
              'Badge Categories',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            buildCategoryFilter(),

            const SizedBox(height: 22),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  selectedCategory == null
                      ? 'All Badges'
                      : '${categoryLabel(selectedCategory!)} Badges',
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${visibleBadges.length}',
                  style: const TextStyle(
                    color: Colors.cyanAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            if (visibleBadges.isEmpty)
              buildEmptyState()
            else
              ...visibleBadges.map(
                (badge) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: BadgeCard(badge: badge),
                ),
              ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
