import 'package:flutter/material.dart';

class BeginnerTipCard extends StatelessWidget {
  final String tip;

  const BeginnerTipCard({super.key, required this.tip});

  @override
  Widget build(BuildContext context) {
    final healthy = Theme.of(context).brightness == Brightness.light;
    final gradientColors = healthy
        ? const [Color(0xFF168A55), Color(0xFF43B97B)]
        : const [Color(0xFF7F00FF), Color(0xFFE100FF)];
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(colors: gradientColors),
        boxShadow: [
          BoxShadow(
            color: (healthy ? Colors.green : Colors.purpleAccent).withAlpha(60),
            blurRadius: 20,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb, color: Colors.white),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              tip,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
