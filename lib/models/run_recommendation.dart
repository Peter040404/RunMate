enum RecommendationPriority { low, medium, high }

class RunRecommendation {
  final String code;
  final String title;
  final RecommendationPriority priority;
  final String explanation;
  final String suggestedAction;

  const RunRecommendation({
    required this.code,
    required this.title,
    required this.priority,
    required this.explanation,
    required this.suggestedAction,
  });

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'title': title,
      'priority': priority.name,
      'explanation': explanation,
      'suggestedAction': suggestedAction,
    };
  }

  factory RunRecommendation.fromMap(Map<String, dynamic> map) {
    return RunRecommendation(
      code: map['code']?.toString() ?? '',
      title: map['title']?.toString() ?? 'Running recommendation',
      priority: RecommendationPriority.values.firstWhere(
        (value) => value.name == map['priority'],
        orElse: () => RecommendationPriority.low,
      ),
      explanation: map['explanation']?.toString() ?? '',
      suggestedAction: map['suggestedAction']?.toString() ?? '',
    );
  }
}
