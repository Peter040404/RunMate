class PersonalBest {
  final String title;
  final String value;
  final DateTime? achievedAt;
  final String explanation;

  const PersonalBest({
    required this.title,
    required this.value,
    required this.explanation,
    this.achievedAt,
  });
}
