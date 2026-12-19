import 'package:flutter/material.dart';

class InformationCard extends StatelessWidget {
  final String timeAdvice;
  final String recoveryAdvice;
  final String goalAdvice;
  final String warmUpTips;

  const InformationCard({
    super.key,
    required this.timeAdvice,
    required this.recoveryAdvice,
    required this.goalAdvice,
    required this.warmUpTips,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.primary.withValues(alpha: 0.45)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildItem(context, "⏰ Best Time", timeAdvice),
            const SizedBox(height: 10),
            _buildItem(context, "🔥 Warm Up", warmUpTips),
            const SizedBox(height: 10),
            _buildItem(context, "🎯 Goal Advice", goalAdvice),
            const SizedBox(height: 10),
            _buildItem(context, "💪 Recovery", recoveryAdvice),
          ],
        ),
      ),
    );
  }

  Widget _buildItem(BuildContext context, String title, String text) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(color: colors.primary, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(text, style: TextStyle(color: colors.onSurfaceVariant)),
      ],
    );
  }
}
