import 'dart:convert';

enum EventDifficulty { beginner, intermediate, advanced }

enum EventStatus { upcoming, full, completed, cancelled }

class RunningEvent {
  final String id;
  final String title;
  final String description;

  final String location;
  final double latitude;
  final double longitude;

  final DateTime dateTime;
  final double distanceKm;
  final EventDifficulty difficulty;

  final String organizerName;
  final String organizerUid;
  final List<String> participantNames;
  final List<String> participantUids;
  final int maximumParticipants;

  final List<String> tags;
  final String imagePath;
  final DateTime createdAt;

  final bool isCancelled;

  const RunningEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.dateTime,
    required this.distanceKm,
    required this.difficulty,
    required this.organizerName,
    this.organizerUid = '',
    required this.participantNames,
    this.participantUids = const [],
    required this.maximumParticipants,
    required this.tags,
    required this.imagePath,
    required this.createdAt,
    this.isCancelled = false,
  });

  int get participantCount => participantNames.length;

  int get remainingSlots {
    final int remaining = maximumParticipants - participantCount;

    return remaining > 0 ? remaining : 0;
  }

  bool get isFull {
    return participantCount >= maximumParticipants;
  }

  bool get hasAvailableSlot {
    return !isFull && !isPast && !isCancelled;
  }

  bool get isPast {
    return dateTime.isBefore(DateTime.now());
  }

  bool get isMorningRun {
    return dateTime.hour >= 5 && dateTime.hour < 12;
  }

  bool get isEveningRun {
    return dateTime.hour >= 17 && dateTime.hour < 22;
  }

  bool get isBeginner {
    return difficulty == EventDifficulty.beginner;
  }

  Duration get remainingTime {
    final Duration difference = dateTime.difference(DateTime.now());

    return difference.isNegative ? Duration.zero : difference;
  }

  double get participationProgress {
    if (maximumParticipants <= 0) {
      return 0.0;
    }

    return (participantCount / maximumParticipants).clamp(0.0, 1.0);
  }

  EventStatus get status {
    if (isCancelled) {
      return EventStatus.cancelled;
    }

    if (isPast) {
      return EventStatus.completed;
    }

    if (isFull) {
      return EventStatus.full;
    }

    return EventStatus.upcoming;
  }

  String get difficultyLabel {
    switch (difficulty) {
      case EventDifficulty.beginner:
        return 'Beginner';
      case EventDifficulty.intermediate:
        return 'Intermediate';
      case EventDifficulty.advanced:
        return 'Advanced';
    }
  }

  String get statusLabel {
    switch (status) {
      case EventStatus.upcoming:
        return 'Upcoming';
      case EventStatus.full:
        return 'Full';
      case EventStatus.completed:
        return 'Completed';
      case EventStatus.cancelled:
        return 'Cancelled';
    }
  }

  String get countdownText {
    if (isCancelled) {
      return 'Event cancelled';
    }

    if (isPast) {
      return 'Event completed';
    }

    final Duration time = remainingTime;

    final int days = time.inDays;
    final int hours = time.inHours % 24;
    final int minutes = time.inMinutes % 60;

    if (days > 0) {
      return 'Starts in $days day${days == 1 ? '' : 's'} '
          '$hours hour${hours == 1 ? '' : 's'}';
    }

    if (hours > 0) {
      return 'Starts in $hours hour${hours == 1 ? '' : 's'} '
          '$minutes minute${minutes == 1 ? '' : 's'}';
    }

    return 'Starts in $minutes minute${minutes == 1 ? '' : 's'}';
  }

  bool hasJoined(String userName) {
    final String normalizedUser = userName.trim().toLowerCase();

    return participantNames.any(
      (name) => name.trim().toLowerCase() == normalizedUser,
    );
  }

  bool isOrganizer(String userName) {
    return organizerName.trim().toLowerCase() == userName.trim().toLowerCase();
  }

  RunningEvent copyWith({
    String? id,
    String? title,
    String? description,
    String? location,
    double? latitude,
    double? longitude,
    DateTime? dateTime,
    double? distanceKm,
    EventDifficulty? difficulty,
    String? organizerName,
    String? organizerUid,
    List<String>? participantNames,
    List<String>? participantUids,
    int? maximumParticipants,
    List<String>? tags,
    String? imagePath,
    DateTime? createdAt,
    bool? isCancelled,
  }) {
    return RunningEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      location: location ?? this.location,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      dateTime: dateTime ?? this.dateTime,
      distanceKm: distanceKm ?? this.distanceKm,
      difficulty: difficulty ?? this.difficulty,
      organizerName: organizerName ?? this.organizerName,
      organizerUid: organizerUid ?? this.organizerUid,
      participantNames: participantNames ?? this.participantNames,
      participantUids: participantUids ?? this.participantUids,
      maximumParticipants: maximumParticipants ?? this.maximumParticipants,
      tags: tags ?? this.tags,
      imagePath: imagePath ?? this.imagePath,
      createdAt: createdAt ?? this.createdAt,
      isCancelled: isCancelled ?? this.isCancelled,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'dateTime': dateTime.toIso8601String(),
      'distanceKm': distanceKm,
      'difficulty': difficulty.name,
      'organizerName': organizerName,
      'organizerUid': organizerUid,
      'participantNames': participantNames,
      'participantUids': participantUids,
      'maximumParticipants': maximumParticipants,
      'tags': tags,
      'imagePath': imagePath,
      'createdAt': createdAt.toIso8601String(),
      'isCancelled': isCancelled,
    };
  }

  factory RunningEvent.fromMap(Map<String, dynamic> map) {
    return RunningEvent(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      location: map['location']?.toString() ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      dateTime:
          DateTime.tryParse(map['dateTime']?.toString() ?? '') ??
          DateTime.now(),
      distanceKm: (map['distanceKm'] as num?)?.toDouble() ?? 0.0,
      difficulty: _difficultyFromString(map['difficulty']?.toString()),
      organizerName: map['organizerName']?.toString() ?? 'Unknown',
      organizerUid: map['organizerUid']?.toString() ?? '',
      participantNames: (map['participantNames'] as List<dynamic>? ?? [])
          .map((name) => name.toString())
          .toList(),
      participantUids: (map['participantUids'] as List<dynamic>? ?? [])
          .map((uid) => uid.toString())
          .toList(),
      maximumParticipants: (map['maximumParticipants'] as num?)?.toInt() ?? 1,
      tags: (map['tags'] as List<dynamic>? ?? [])
          .map((tag) => tag.toString())
          .toList(),
      imagePath: map['imagePath']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      isCancelled: map['isCancelled'] as bool? ?? false,
    );
  }

  static EventDifficulty _difficultyFromString(String? value) {
    return EventDifficulty.values.firstWhere(
      (difficulty) => difficulty.name == value,
      orElse: () => EventDifficulty.beginner,
    );
  }

  String toJson() {
    return jsonEncode(toMap());
  }

  factory RunningEvent.fromJson(String source) {
    return RunningEvent.fromMap(
      Map<String, dynamic>.from(jsonDecode(source) as Map),
    );
  }
}
