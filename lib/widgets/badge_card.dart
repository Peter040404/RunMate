import 'package:flutter/material.dart' hide Badge;
import 'package:intl/intl.dart';

import '../models/badge.dart';

class BadgeCard extends StatelessWidget {
  final Badge badge;

  const BadgeCard({super.key, required this.badge});

  String get categoryName {
    switch (badge.category) {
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

  String get unlockDateText {
    final DateTime? date = badge.unlockedDate;

    if (date == null) {
      return 'Not unlocked yet';
    }

    return 'Unlocked on ${DateFormat('dd MMM yyyy').format(date)}';
  }

  @override
  Widget build(BuildContext context) {
    final bool unlocked = badge.isUnlocked;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: unlocked ? const Color(0xFF11182B) : const Color(0xFF151822),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: unlocked
              ? Colors.cyanAccent.withValues(alpha: 0.45)
              : Colors.white.withValues(alpha: 0.08),
        ),
        boxShadow: unlocked
            ? [
                BoxShadow(
                  color: Colors.cyanAccent.withValues(alpha: 0.10),
                  blurRadius: 18,
                ),
              ]
            : [],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildBadgeIcon(unlocked),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        badge.title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: unlocked ? Colors.white : Colors.white54,
                        ),
                      ),
                    ),

                    if (unlocked)
                      const Icon(
                        Icons.check_circle,
                        color: Colors.greenAccent,
                        size: 22,
                      )
                    else
                      const Icon(
                        Icons.lock_outline,
                        color: Colors.white38,
                        size: 21,
                      ),
                  ],
                ),

                const SizedBox(height: 5),

                Text(
                  categoryName,
                  style: TextStyle(
                    fontSize: 12,
                    color: unlocked ? Colors.cyanAccent : Colors.white38,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 9),

                Text(
                  badge.description,
                  style: TextStyle(
                    color: unlocked ? Colors.white70 : Colors.white38,
                    height: 1.35,
                  ),
                ),

                const SizedBox(height: 14),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      badge.progressText,
                      style: TextStyle(
                        fontSize: 13,
                        color: unlocked ? Colors.white70 : Colors.white38,
                      ),
                    ),
                    Text(
                      '${(badge.progress * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        color: unlocked ? Colors.cyanAccent : Colors.white38,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: badge.progress,
                    minHeight: 9,
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      unlocked ? Colors.cyanAccent : Colors.white24,
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  unlockDateText,
                  style: TextStyle(
                    fontSize: 12,
                    color: unlocked ? Colors.greenAccent : Colors.white30,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildBadgeIcon(bool unlocked) {
    return Container(
      width: 66,
      height: 66,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: unlocked
            ? const LinearGradient(
                colors: [Color(0xFF00F5A0), Color(0xFF00D9F5)],
              )
            : null,
        color: unlocked ? null : Colors.white.withValues(alpha: 0.06),
        boxShadow: unlocked
            ? [
                BoxShadow(
                  color: Colors.cyanAccent.withValues(alpha: 0.25),
                  blurRadius: 16,
                ),
              ]
            : [],
      ),
      child: Center(
        child: Text(
          badge.icon,
          style: TextStyle(
            fontSize: 31,
            color: unlocked ? null : Colors.white24,
          ),
        ),
      ),
    );
  }
}
