import 'package:flutter/material.dart';

import '../algorithms/measurement_error_calculator.dart';
import '../models/run_record.dart';
import '../services/storage_service.dart';

class MeasurementEvaluationScreen extends StatefulWidget {
  const MeasurementEvaluationScreen({super.key});

  @override
  State<MeasurementEvaluationScreen> createState() =>
      _MeasurementEvaluationScreenState();
}

class _MeasurementEvaluationScreenState
    extends State<MeasurementEvaluationScreen> {
  final storage = StorageService();
  final referenceDistance = TextEditingController();
  final referenceSteps = TextEditingController();
  final referenceCadence = TextEditingController();
  List<RunRecord> runs = [];
  RunRecord? selected;
  List<(String, MeasurementError)> results = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final loaded = await storage.loadRuns();
    loaded.sort((a, b) => b.date.compareTo(a.date));
    if (!mounted) return;
    setState(() {
      runs = loaded;
      selected = loaded.isEmpty ? null : loaded.first;
    });
  }

  void calculate() {
    final run = selected;
    if (run == null) return;
    const calculator = MeasurementErrorCalculator();
    final List<(String, MeasurementError)> calculated = [];
    void add(String label, String source, double measured) {
      final reference = double.tryParse(source);
      if (reference != null && reference >= 0) {
        calculated.add((
          label,
          calculator.calculate(reference: reference, measured: measured),
        ));
      }
    }

    add('Distance (km)', referenceDistance.text, run.distanceKm);
    add('Steps', referenceSteps.text, run.totalSteps.toDouble());
    add('Cadence (spm)', referenceCadence.text, run.avgCadence);
    setState(() => results = calculated);
  }

  @override
  void dispose() {
    referenceDistance.dispose();
    referenceSteps.dispose();
    referenceCadence.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Measurement Evaluation')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Compare RunMate with a known reference',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Use a measured track distance, manual step counter, or treadmill cadence as the reference.',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<RunRecord>(
            initialValue: selected,
            decoration: const InputDecoration(labelText: 'Recorded run'),
            items: runs
                .map(
                  (run) => DropdownMenuItem(
                    value: run,
                    child: Text(
                      '${run.date.toLocal()} • ${run.distanceKm.toStringAsFixed(2)} km',
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => selected = value),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: referenceDistance,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Reference distance (km)',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: referenceSteps,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Reference steps'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: referenceCadence,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Reference cadence (spm)',
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: selected == null ? null : calculate,
            icon: const Icon(Icons.calculate),
            label: const Text('Calculate measurement error'),
          ),
          const SizedBox(height: 18),
          ...results.map(
            (entry) => Card(
              child: ListTile(
                title: Text(entry.$1),
                subtitle: Text(
                  'Absolute error: ${entry.$2.absoluteError.toStringAsFixed(2)}',
                ),
                trailing: Text(
                  entry.$2.percentageError == null
                      ? '--'
                      : '${entry.$2.percentageError!.toStringAsFixed(1)}%',
                  style: const TextStyle(
                    color: Colors.cyanAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
