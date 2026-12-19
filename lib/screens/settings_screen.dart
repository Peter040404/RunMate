import 'package:flutter/material.dart';
import '../models/user_profile.dart';
import '../services/storage_service.dart';
import '../widgets/neon_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final StorageService storage = StorageService();

  bool isLoading = true;
  late TextEditingController nameController;
  late TextEditingController weightController;
  late TextEditingController heightController;
  UserProfile profile = UserProfile.initial();

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController();
    weightController = TextEditingController();
    heightController = TextEditingController();
    loadSettings();
  }

  Future<void> loadSettings() async {
    final loadedProfile = await storage.loadProfile();

    setState(() {
      profile = loadedProfile;
      nameController.text = loadedProfile.name;
      weightController.text = loadedProfile.weightKg.toStringAsFixed(0);
      heightController.text = loadedProfile.heightCm.toStringAsFixed(0);
      isLoading = false;
    });
  }

  Future<void> saveSettings() async {
    final double parsedWeight =
        double.tryParse(weightController.text) ?? profile.weightKg;
    final double parsedHeight =
        double.tryParse(heightController.text) ?? profile.heightCm;
    if (parsedWeight < 25 ||
        parsedWeight > 300 ||
        parsedHeight < 100 ||
        parsedHeight > 250) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter a weight of 25–300 kg and height of 100–250 cm.',
          ),
        ),
      );
      return;
    }
    final updatedProfile = UserProfile(
      name: nameController.text.trim().isEmpty
          ? 'Runner'
          : nameController.text.trim(),
      weightKg: parsedWeight,
      heightCm: parsedHeight,
      sex: profile.sex,
      level: profile.level,
      darkMode: profile.darkMode,
      notificationsEnabled: profile.notificationsEnabled,
      voiceFeedbackEnabled: false,
      voiceLanguage: profile.voiceLanguage,
      voiceDistanceUpdates: profile.voiceDistanceUpdates,
      voiceTimeUpdates: profile.voiceTimeUpdates,
      voiceCadenceAlerts: profile.voiceCadenceAlerts,
      voiceGoalUpdates: profile.voiceGoalUpdates,
    );

    await storage.saveProfile(updatedProfile);

    if (!mounted) return;

    setState(() {
      profile = updatedProfile;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Settings saved successfully')),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    weightController.dispose();
    heightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profile Settings'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          NeonCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Personal Information',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: heightController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Height (cm)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<ProfileSex>(
                  initialValue: profile.sex,
                  decoration: const InputDecoration(
                    labelText: 'Sex (optional)',
                    border: OutlineInputBorder(),
                  ),
                  items: ProfileSex.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value.label),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => profile = profile.copyWith(sex: value));
                    }
                  },
                ),
                const SizedBox(height: 8),
                const Text(
                  'Weight is used for the calorie estimate. Height provides context for step length. Sex is optional and does not change coaching without a validated reason.',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: weightController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Weight (kg)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          NeonCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Preferences',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  value: profile.notificationsEnabled,
                  onChanged: (value) {
                    setState(() {
                      profile = profile.copyWith(notificationsEnabled: value);
                    });
                  },
                  title: const Text('Enable Notifications'),
                  contentPadding: EdgeInsets.zero,
                ),
                SwitchListTile(
                  value: profile.darkMode,
                  onChanged: (value) {
                    setState(() {
                      profile = profile.copyWith(darkMode: value);
                    });
                  },
                  title: const Text('Dark Mode'),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: saveSettings,
              child: const Text(
                'Save Settings',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
