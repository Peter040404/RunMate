class RunSplit {
  final int kilometre;
  final int durationSeconds;
  final double paceMinPerKm;
  final double averageCadence;

  const RunSplit({
    required this.kilometre,
    required this.durationSeconds,
    required this.paceMinPerKm,
    this.averageCadence = 0,
  });

  Map<String, dynamic> toMap() => {
    'kilometre': kilometre,
    'durationSeconds': durationSeconds,
    'paceMinPerKm': paceMinPerKm,
    'averageCadence': averageCadence,
  };

  factory RunSplit.fromMap(Map<String, dynamic> map) => RunSplit(
    kilometre: (map['kilometre'] as num?)?.toInt() ?? 0,
    durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
    paceMinPerKm: _safe(map['paceMinPerKm']),
    averageCadence: _safe(map['averageCadence']),
  );

  static double _safe(dynamic value) {
    final parsed = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '') ?? 0;
    return parsed.isFinite && parsed >= 0 ? parsed : 0;
  }
}
