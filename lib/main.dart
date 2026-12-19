import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'services/notification_service.dart';
import 'services/theme_preference_service.dart';
import 'screens/run_screen.dart';
//import 'screens/summary_screen.dart';
import 'screens/analytics_screen.dart';
import 'screens/ai_assistant_screen.dart';
import 'screens/training_goals_screen.dart';
import 'screens/history_screen.dart';
import 'screens/community_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/badge_screen.dart';
import 'screens/running_places_screen.dart';
import 'screens/account_screen.dart';
import 'screens/training_plan_screen.dart';
import 'screens/recovery_check_in_screen.dart';
import 'screens/personal_bests_screen.dart';
import 'screens/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  try {
    await NotificationService().initialize();
  } catch (error) {
    debugPrint('Notification initialization deferred: $error');
  }
  await ThemePreferenceService.instance.load();
  runApp(const RunMateApp());
}

class RunMateApp extends StatelessWidget {
  const RunMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RunMate',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0F1E),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0A0F1E),
          elevation: 0,
          centerTitle: true,
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.cyanAccent,
          brightness: Brightness.dark,
          surface: const Color(0xFF11182B),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF11182B),
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.cyanAccent.withValues(alpha: 0.10)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF151E33),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Colors.cyanAccent, width: 1.5),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.cyanAccent,
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.cyanAccent,
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        dividerTheme: DividerThemeData(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => const AuthGate(),
        '/run': (_) => const RunScreen(),
        // '/summary': (_) => const SummaryScreen(),
        '/analytics': (_) => const AnalyticsScreen(),
        '/ai': (_) => const AIAssistantScreen(),
        '/goals': (_) => const TrainingGoalsScreen(),
        '/history': (_) => const HistoryScreen(),
        '/community': (_) => const CommunityScreen(),
        '/profile': (_) => const ProfileScreen(),
        '/settings': (_) => const SettingsScreen(),
        '/badges': (_) => const BadgeScreen(),
        '/places': (_) => const RunningPlacesScreen(),
        '/account': (_) => const AccountScreen(),
        '/training-plan': (_) => const TrainingPlanScreen(),
        '/recovery': (_) => const RecoveryCheckInScreen(),
        '/personal-bests': (_) => const PersonalBestsScreen(),
      },
    );
  }
}
