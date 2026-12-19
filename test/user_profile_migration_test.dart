import 'package:flutter_test/flutter_test.dart';
import 'package:myapp/models/user_profile.dart';

void main() {
  test('legacy profile defaults voice feedback to disabled', () {
    final UserProfile profile = UserProfile.fromMap({
      'name': 'Runner',
      'weightKg': 60,
      'level': 'Beginner',
      'darkMode': true,
      'notificationsEnabled': true,
    });

    expect(profile.voiceFeedbackEnabled, isFalse);
    expect(profile.heightCm, 165);
    expect(profile.sex, ProfileSex.preferNotToSay);
  });

  test('height and optional sex round trip', () {
    final profile = UserProfile.initial().copyWith(
      heightCm: 172,
      sex: ProfileSex.female,
    );
    final restored = UserProfile.fromMap(profile.toMap());
    expect(restored.heightCm, 172);
    expect(restored.sex, ProfileSex.female);
  });

  test('voice feedback setting round trips and copyWith preserves fields', () {
    final UserProfile original = UserProfile.initial();
    final UserProfile enabled = original.copyWith(voiceFeedbackEnabled: true);
    final UserProfile decoded = UserProfile.fromMap(enabled.toMap());

    expect(decoded.voiceFeedbackEnabled, isTrue);
    expect(decoded.name, original.name);
    expect(decoded.weightKg, original.weightKg);
  });
}
