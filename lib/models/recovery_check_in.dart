class RecoveryCheckIn {
  final DateTime date;
  final double sleepHours;
  final int fatigue;
  final int soreness;
  final int mood;

  const RecoveryCheckIn({
    required this.date,
    required this.sleepHours,
    required this.fatigue,
    required this.soreness,
    required this.mood,
  });

  double get readinessScore {
    final sleep = (sleepHours / 8).clamp(0.0, 1.0) * 35;
    final fatigueScore = (6 - fatigue.clamp(1, 5)) / 5 * 25;
    final sorenessScore = (6 - soreness.clamp(1, 5)) / 5 * 20;
    final moodScore = mood.clamp(1, 5) / 5 * 20;
    return (sleep + fatigueScore + sorenessScore + moodScore).clamp(0, 100);
  }

  String get status => readinessScore >= 75
      ? 'Ready'
      : readinessScore >= 50
      ? 'Maintain'
      : 'Recover';

  String get recommendation => switch (status) {
    'Ready' => 'You appear ready for the planned session. Keep normal safety checks.',
    'Maintain' => 'Prefer an easy or reduced session and reassess how you feel.',
    _ => 'Choose rest, walking, or a very easy session. Stop if you feel pain.',
  };

  Map<String, dynamic> toMap() => {
    'date': date.toIso8601String(),
    'sleepHours': sleepHours,
    'fatigue': fatigue,
    'soreness': soreness,
    'mood': mood,
  };

  factory RecoveryCheckIn.fromMap(Map<String, dynamic> map) => RecoveryCheckIn(
    date: DateTime.tryParse(map['date']?.toString() ?? '') ?? DateTime.now(),
    sleepHours: (map['sleepHours'] as num?)?.toDouble() ?? 0,
    fatigue: (map['fatigue'] as num?)?.toInt() ?? 3,
    soreness: (map['soreness'] as num?)?.toInt() ?? 3,
    mood: (map['mood'] as num?)?.toInt() ?? 3,
  );
}
