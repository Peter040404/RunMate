import 'package:flutter/material.dart';

import '../models/recovery_check_in.dart';
import '../services/storage_service.dart';

class RecoveryCheckInScreen extends StatefulWidget {
  const RecoveryCheckInScreen({super.key});

  @override
  State<RecoveryCheckInScreen> createState() => _RecoveryCheckInScreenState();
}

class _RecoveryCheckInScreenState extends State<RecoveryCheckInScreen> {
  double sleep = 7;
  double fatigue = 3;
  double soreness = 2;
  double mood = 4;
  RecoveryCheckIn? latest;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final values = await StorageService().loadRecoveryCheckIns();
    if (!mounted || values.isEmpty) return;
    setState(() => latest = values.first);
  }

  Future<void> save() async {
    final value = RecoveryCheckIn(
      date: DateTime.now(),
      sleepHours: sleep,
      fatigue: fatigue.round(),
      soreness: soreness.round(),
      mood: mood.round(),
    );
    await StorageService().saveRecoveryCheckIn(value);
    if (!mounted) return;
    setState(() => latest = value);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Today’s recovery check-in was saved.')),
    );
  }

  Widget slider(String label, double value, ValueChanged<double> changed) =>
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$label: ${value.round()} / 5'),
              Slider(
                value: value,
                min: 1,
                max: 5,
                divisions: 4,
                label: '${value.round()}',
                onChanged: changed,
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Recovery Check-in')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (latest != null)
          Card(
            color: latest!.readinessScore >= 75
                ? Colors.green.withValues(alpha: .16)
                : Colors.orange.withValues(alpha: .16),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${latest!.status} • ${latest!.readinessScore.toStringAsFixed(0)}/100',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(latest!.recommendation),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        Text('Sleep: ${sleep.toStringAsFixed(1)} hours'),
        Slider(
          value: sleep,
          min: 0,
          max: 12,
          divisions: 24,
          onChanged: (value) => setState(() => sleep = value),
        ),
        slider('Fatigue', fatigue, (value) => setState(() => fatigue = value)),
        slider('Muscle soreness', soreness, (value) => setState(() => soreness = value)),
        slider('Mood', mood, (value) => setState(() => mood = value)),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: save,
          icon: const Icon(Icons.favorite),
          label: const Text('Calculate Readiness'),
        ),
        const SizedBox(height: 12),
        const Text(
          'This wellness score is training guidance, not a medical diagnosis.',
          style: TextStyle(color: Colors.white54, fontSize: 12),
        ),
      ],
    ),
  );
}
