import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/personal_best.dart';
import '../services/personal_best_service.dart';
import '../services/storage_service.dart';

class PersonalBestsScreen extends StatefulWidget {
  const PersonalBestsScreen({super.key});

  @override
  State<PersonalBestsScreen> createState() => _PersonalBestsScreenState();
}

class _PersonalBestsScreenState extends State<PersonalBestsScreen> {
  bool loading = true;
  List<PersonalBest> bests = const [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final runs = await StorageService().loadRuns();
    if (!mounted) return;
    setState(() {
      bests = const PersonalBestService().calculate(runs);
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Personal Bests')),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : bests.isEmpty
        ? const Center(child: Text('Complete a run to create personal bests.'))
        : RefreshIndicator(
            onRefresh: load,
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: bests.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final best = bests[index];
                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(18),
                    leading: const CircleAvatar(
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.black,
                      child: Icon(Icons.emoji_events),
                    ),
                    title: Text(best.title),
                    subtitle: Text(
                      '${best.explanation}\n${best.achievedAt == null ? 'Not available yet' : DateFormat('dd MMM yyyy').format(best.achievedAt!)}',
                    ),
                    isThreeLine: true,
                    trailing: Text(
                      best.value,
                      style: const TextStyle(
                        color: Colors.cyanAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
  );
}
