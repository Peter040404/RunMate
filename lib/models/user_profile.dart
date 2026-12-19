enum ProfileSex { female, male, preferNotToSay }

enum VoiceLanguage { english, bahasaMelayu, chinese }

extension VoiceLanguageDetails on VoiceLanguage {
  String get label => switch (this) {
    VoiceLanguage.english => 'English',
    VoiceLanguage.bahasaMelayu => 'Bahasa Melayu',
    VoiceLanguage.chinese => '中文',
  };

  String get locale => switch (this) {
    VoiceLanguage.english => 'en-US',
    VoiceLanguage.bahasaMelayu => 'ms-MY',
    VoiceLanguage.chinese => 'zh-CN',
  };
}

extension ProfileSexDetails on ProfileSex {
  String get label => switch (this) {
    ProfileSex.female => 'Female',
    ProfileSex.male => 'Male',
    ProfileSex.preferNotToSay => 'Prefer not to say',
  };
}

class UserProfile {
  final String name;
  final double weightKg;
  final double heightCm;
  final ProfileSex sex;
  final String level;
  final bool darkMode;
  final bool notificationsEnabled;
  final bool voiceFeedbackEnabled;
  final VoiceLanguage voiceLanguage;
  final bool voiceDistanceUpdates;
  final bool voiceTimeUpdates;
  final bool voiceCadenceAlerts;
  final bool voiceGoalUpdates;

  UserProfile({
    required this.name,
    required this.weightKg,
    this.heightCm = 165,
    this.sex = ProfileSex.preferNotToSay,
    required this.level,
    required this.darkMode,
    required this.notificationsEnabled,
    this.voiceFeedbackEnabled = false,
    this.voiceLanguage = VoiceLanguage.english,
    this.voiceDistanceUpdates = true,
    this.voiceTimeUpdates = true,
    this.voiceCadenceAlerts = true,
    this.voiceGoalUpdates = true,
  });

  factory UserProfile.initial() {
    return UserProfile(
      name: 'Runner',
      weightKg: 60,
      heightCm: 165,
      sex: ProfileSex.preferNotToSay,
      level: 'Beginner',
      darkMode: true,
      notificationsEnabled: true,
      voiceFeedbackEnabled: false,
      voiceLanguage: VoiceLanguage.english,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'weightKg': weightKg,
      'heightCm': heightCm,
      'sex': sex.name,
      'level': level,
      'darkMode': darkMode,
      'notificationsEnabled': notificationsEnabled,
      'voiceFeedbackEnabled': voiceFeedbackEnabled,
      'voiceLanguage': voiceLanguage.name,
      'voiceDistanceUpdates': voiceDistanceUpdates,
      'voiceTimeUpdates': voiceTimeUpdates,
      'voiceCadenceAlerts': voiceCadenceAlerts,
      'voiceGoalUpdates': voiceGoalUpdates,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      name: map['name'] ?? 'Runner',
      weightKg: (map['weightKg'] as num?)?.toDouble() ?? 60,
      heightCm: (map['heightCm'] as num?)?.toDouble() ?? 165,
      sex: ProfileSex.values.firstWhere(
        (value) => value.name == map['sex']?.toString(),
        orElse: () => ProfileSex.preferNotToSay,
      ),
      level: map['level'] ?? 'Beginner',
      darkMode: map['darkMode'] ?? true,
      notificationsEnabled: map['notificationsEnabled'] ?? true,
      voiceFeedbackEnabled: map['voiceFeedbackEnabled'] as bool? ?? false,
      voiceLanguage: VoiceLanguage.values.firstWhere(
        (value) => value.name == map['voiceLanguage']?.toString(),
        orElse: () => VoiceLanguage.english,
      ),
      voiceDistanceUpdates: map['voiceDistanceUpdates'] as bool? ?? true,
      voiceTimeUpdates: map['voiceTimeUpdates'] as bool? ?? true,
      voiceCadenceAlerts: map['voiceCadenceAlerts'] as bool? ?? true,
      voiceGoalUpdates: map['voiceGoalUpdates'] as bool? ?? true,
    );
  }

  UserProfile copyWith({
    String? name,
    double? weightKg,
    double? heightCm,
    ProfileSex? sex,
    String? level,
    bool? darkMode,
    bool? notificationsEnabled,
    bool? voiceFeedbackEnabled,
    VoiceLanguage? voiceLanguage,
    bool? voiceDistanceUpdates,
    bool? voiceTimeUpdates,
    bool? voiceCadenceAlerts,
    bool? voiceGoalUpdates,
  }) {
    return UserProfile(
      name: name ?? this.name,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      sex: sex ?? this.sex,
      level: level ?? this.level,
      darkMode: darkMode ?? this.darkMode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      voiceFeedbackEnabled: voiceFeedbackEnabled ?? this.voiceFeedbackEnabled,
      voiceLanguage: voiceLanguage ?? this.voiceLanguage,
      voiceDistanceUpdates: voiceDistanceUpdates ?? this.voiceDistanceUpdates,
      voiceTimeUpdates: voiceTimeUpdates ?? this.voiceTimeUpdates,
      voiceCadenceAlerts: voiceCadenceAlerts ?? this.voiceCadenceAlerts,
      voiceGoalUpdates: voiceGoalUpdates ?? this.voiceGoalUpdates,
    );
  }
}
