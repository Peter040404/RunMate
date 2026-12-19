import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/run_record.dart';
import '../models/run_recommendation.dart';
import '../models/run_type.dart';

class RunDetailScreen extends StatelessWidget {
  final RunRecord run;

  const RunDetailScreen({super.key, required this.run});

  String formatDuration(int totalSeconds) {
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final List<LatLng> route = run.latLngRoute;
    final bool hasRoute = route.isNotEmpty;

    final LatLng initialPoint = hasRoute
        ? route.last
        : const LatLng(3.1390, 101.6869);

    return Scaffold(
      appBar: AppBar(title: const Text('Run Details'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.flag_outlined),
                    title: const Text('Session Type'),
                    trailing: Text(run.runType.shortLabel),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.social_distance),
                    title: const Text('Distance'),
                    trailing: Text('${run.distanceKm.toStringAsFixed(2)} km'),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.timer),
                    title: const Text('Duration'),
                    trailing: Text(formatDuration(run.durationSeconds)),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.local_fire_department),
                    title: const Text('Calories'),
                    trailing: Text('${run.calories.toStringAsFixed(0)} kcal'),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.speed),
                    title: const Text('Pace'),
                    trailing: Text(
                      '${run.avgPaceMinPerKm.toStringAsFixed(2)} min/km',
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.directions_walk),
                    title: const Text('Cadence'),
                    trailing: Text('${run.avgCadence.toStringAsFixed(0)} spm'),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.numbers),
                    title: const Text('Steps'),
                    trailing: Text('${run.totalSteps}'),
                  ),
                  if (run.totalSteps > 0)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.straighten),
                      title: const Text('Average Step Length'),
                      trailing: Text(
                        '${(run.distanceKm * 1000 / run.totalSteps).toStringAsFixed(2)} m',
                      ),
                    ),
                  if (run.bodyWeightKgUsed > 0)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calculate_outlined),
                      title: const Text('Calorie Basis'),
                      trailing: Text(
                        '${run.bodyWeightKgUsed.toStringAsFixed(0)} kg × km',
                      ),
                    ),
                  if (run.perceivedEffort > 0)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.psychology_outlined),
                      title: const Text('Perceived Effort'),
                      trailing: Text('${run.perceivedEffort} / 10'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          _buildConsistencyCard(),
          if (run.splits.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildSplitsCard(),
          ],
          if (run.recommendations.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildRecommendationsCard(),
          ],
          const SizedBox(height: 20),
          const Text(
            'Route Map',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Container(
            height: 320,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18)),
            child: hasRoute
                ? FlutterMap(
                    options: MapOptions(
                      initialCenter: initialPoint,
                      initialZoom: 16,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.runmate.app',
                      ),
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: route,
                            strokeWidth: 5,
                            color: Colors.blueAccent,
                          ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: route.first,
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.play_circle_fill,
                              color: Colors.green,
                              size: 32,
                            ),
                          ),
                          Marker(
                            point: route.last,
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.location_on,
                              color: Colors.red,
                              size: 32,
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : Container(
                    color: Colors.black12,
                    child: const Center(child: Text('No route data available')),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSplitsCard() => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kilometre Splits',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...run.splits.map(
            (split) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(child: Text('${split.kilometre}')),
              title: Text('${formatDuration(split.durationSeconds)} /km'),
              trailing: Text(
                split.averageCadence > 0
                    ? '${split.averageCadence.toStringAsFixed(0)} spm'
                    : '-- spm',
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildConsistencyCard() {
    final result = run.paceConsistency;
    final bool hasEnoughSamples = result.validSampleCount >= 3;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pace Consistency',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              result.classificationLabel,
              style: const TextStyle(
                color: Colors.cyanAccent,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasEnoughSamples
                  ? 'Score: ${result.consistencyScore.toStringAsFixed(0)} / 100 • '
                        '${result.validSampleCount} valid samples'
                  : 'At least 3 valid pace samples are required. Older or short runs may not contain enough data.',
            ),
            if (hasEnoughSamples) ...[
              const SizedBox(height: 6),
              Text(
                'Variation: ${(result.coefficientOfVariation * 100).toStringAsFixed(1)}% • '
                'Standard deviation: ${result.standardDeviation.toStringAsFixed(2)} min/km',
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationsCard() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Saved Recommendations',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...run.recommendations.map(_buildRecommendation),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendation(RunRecommendation recommendation) {
    final Color color = switch (recommendation.priority) {
      RecommendationPriority.high => Colors.redAccent,
      RecommendationPriority.medium => Colors.orangeAccent,
      RecommendationPriority.low => Colors.greenAccent,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.tips_and_updates_outlined, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recommendation.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(recommendation.explanation),
                const SizedBox(height: 4),
                Text(
                  'Next action: ${recommendation.suggestedAction}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
