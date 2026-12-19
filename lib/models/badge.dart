enum BadgeCategory {
  beginner,
  distance,
  calories,
  pace,
  cadence,
  goal,
  consistency,
}

class Badge {
  final String id;
  final String title;
  final String description;
  final String icon;
  final BadgeCategory category;

  final bool isUnlocked;
  final DateTime? unlockedDate;

  final double currentProgress;
  final double targetProgress;
  final String progressUnit;

  const Badge({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.category,
    required this.isUnlocked,
    required this.unlockedDate,
    required this.currentProgress,
    required this.targetProgress,
    required this.progressUnit,
  });

  double get progress {
    if (targetProgress <= 0) {
      return isUnlocked ? 1.0 : 0.0;
    }

    final double value = currentProgress / targetProgress;

    if (value.isNaN || value.isInfinite || value < 0) {
      return 0.0;
    }

    return value.clamp(0.0, 1.0);
  }

  String get progressText {
    if (progressUnit.isEmpty) {
      return '${currentProgress.toStringAsFixed(0)} / '
          '${targetProgress.toStringAsFixed(0)}';
    }

    return '${formatNumber(currentProgress)} / '
        '${formatNumber(targetProgress)} $progressUnit';
  }

  String formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }

    return value.toStringAsFixed(2);
  }

  Badge copyWith({
    String? id,
    String? title,
    String? description,
    String? icon,
    BadgeCategory? category,
    bool? isUnlocked,
    DateTime? unlockedDate,
    double? currentProgress,
    double? targetProgress,
    String? progressUnit,
  }) {
    return Badge(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      category: category ?? this.category,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedDate: unlockedDate ?? this.unlockedDate,
      currentProgress: currentProgress ?? this.currentProgress,
      targetProgress: targetProgress ?? this.targetProgress,
      progressUnit: progressUnit ?? this.progressUnit,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'icon': icon,
      'category': category.name,
      'isUnlocked': isUnlocked,
      'unlockedDate': unlockedDate?.toIso8601String(),
      'currentProgress': currentProgress,
      'targetProgress': targetProgress,
      'progressUnit': progressUnit,
    };
  }

  factory Badge.fromJson(Map<String, dynamic> json) {
    return Badge(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Unknown Badge',
      description: json['description'] as String? ?? '',
      icon: json['icon'] as String? ?? '🏅',
      category: BadgeCategory.values.firstWhere(
        (category) => category.name == (json['category'] as String? ?? ''),
        orElse: () => BadgeCategory.beginner,
      ),
      isUnlocked: json['isUnlocked'] as bool? ?? false,
      unlockedDate: json['unlockedDate'] == null
          ? null
          : DateTime.tryParse(json['unlockedDate'] as String),
      currentProgress: (json['currentProgress'] as num?)?.toDouble() ?? 0.0,
      targetProgress: (json['targetProgress'] as num?)?.toDouble() ?? 1.0,
      progressUnit: json['progressUnit'] as String? ?? '',
    );
  }
}
