import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/run_record.dart';
import '../models/user_profile.dart';
import '../models/goal_plan.dart';
import '../models/active_run_draft.dart';
import '../models/recovery_check_in.dart';

class StorageService {
  static const String _runsKey = 'run_records_v2';
  static const String _profileKey = 'user_profile_v1';
  static const String _goalKey = 'goal_plan_v1';
  static const String _activeRunKey = 'active_run_v1';
  static const String _recoveryKey = 'recovery_check_ins_v1';

  User? get _firebaseUser =>
      Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser;

  DocumentReference<Map<String, dynamic>> _userDocument(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _runCollection(String uid) =>
      _userDocument(uid).collection('runs');

  Future<List<RunRecord>> _loadLocalRuns() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_runsKey) ?? [];
    return raw.map((e) => RunRecord.fromJson(e)).toList();
  }

  Future<void> _saveLocalRuns(List<RunRecord> runs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_runsKey, runs.map((e) => e.toJson()).toList());
  }

  Future<List<RunRecord>> loadRuns() async {
    final List<RunRecord> local = await _loadLocalRuns();
    final User? user = _firebaseUser;
    if (user == null) return local;
    try {
      final snapshot = await _runCollection(user.uid).get();
      final Map<String, RunRecord> merged = {
        for (final run in local) run.id: run,
        for (final document in snapshot.docs)
          document.id: RunRecord.fromMap(document.data()),
      };
      final List<RunRecord> result = merged.values.toList();
      await _saveLocalRuns(result);
      return result;
    } catch (_) {
      return local;
    }
  }

  Future<void> saveRuns(List<RunRecord> runs) async {
    await _saveLocalRuns(runs);
    final User? user = _firebaseUser;
    if (user == null) return;
    for (final RunRecord run in runs) {
      await _runCollection(user.uid).doc(run.id).set(run.toMap());
    }
  }

  Future<void> addRun(RunRecord record) async {
    final runs = await loadRuns();
    runs.add(record);
    await saveRuns(runs);
  }

  Future<void> deleteRun(String id) async {
    final runs = await loadRuns();
    runs.removeWhere((e) => e.id == id);
    await saveRuns(runs);
    final User? user = _firebaseUser;
    if (user != null) await _runCollection(user.uid).doc(id).delete();
  }

  Future<UserProfile> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileKey);

    final UserProfile local = raw == null
        ? UserProfile.initial()
        : UserProfile.fromMap(
            Map<String, dynamic>.from(jsonDecode(raw) as Map),
          );
    final User? user = _firebaseUser;
    if (user == null) return local;
    try {
      final snapshot = await _userDocument(user.uid).get();
      final dynamic cloud = snapshot.data()?['profile'];
      if (cloud is Map) {
        final profile = UserProfile.fromMap(Map<String, dynamic>.from(cloud));
        await _saveLocalProfile(profile);
        return profile;
      }
      await _userDocument(
        user.uid,
      ).set({'profile': local.toMap()}, SetOptions(merge: true));
    } catch (_) {}
    return local;
  }

  Future<void> saveProfile(UserProfile profile) async {
    await _saveLocalProfile(profile);
    final User? user = _firebaseUser;
    if (user != null) {
      await _userDocument(
        user.uid,
      ).set({'profile': profile.toMap()}, SetOptions(merge: true));
    }
  }

  Future<void> _saveLocalProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile.toMap()));
  }

  Future<GoalPlan> loadGoalPlan() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_goalKey);

    final GoalPlan local = raw == null
        ? GoalPlan.initial()
        : GoalPlan.fromMap(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    final User? user = _firebaseUser;
    if (user == null) return local;
    try {
      final snapshot = await _userDocument(user.uid).get();
      final dynamic cloud = snapshot.data()?['goalPlan'];
      if (cloud is Map) {
        final plan = GoalPlan.fromMap(Map<String, dynamic>.from(cloud));
        await _saveLocalGoalPlan(plan);
        return plan;
      }
      await _userDocument(
        user.uid,
      ).set({'goalPlan': local.toMap()}, SetOptions(merge: true));
    } catch (_) {}
    return local;
  }

  Future<void> saveGoalPlan(GoalPlan plan) async {
    await _saveLocalGoalPlan(plan);
    final User? user = _firebaseUser;
    if (user != null) {
      await _userDocument(
        user.uid,
      ).set({'goalPlan': plan.toMap()}, SetOptions(merge: true));
    }
  }

  Future<void> _saveLocalGoalPlan(GoalPlan plan) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_goalKey, jsonEncode(plan.toMap()));
  }

  Future<void> synchronizeCurrentUser() async {
    final User? user = _firebaseUser;
    if (user == null) return;
    final List<RunRecord> runs = await _loadLocalRuns();
    for (final run in runs) {
      await _runCollection(user.uid).doc(run.id).set(run.toMap());
    }
    await loadProfile();
    await loadGoalPlan();
    await loadRuns();
  }

  Future<void> saveActiveRun(ActiveRunDraft draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeRunKey, jsonEncode(draft.toMap()));
  }

  Future<ActiveRunDraft?> loadActiveRun() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_activeRunKey);
    if (raw == null) return null;
    try {
      return ActiveRunDraft.fromMap(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      await prefs.remove(_activeRunKey);
      return null;
    }
  }

  Future<void> clearActiveRun() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_activeRunKey);
  }

  Future<List<RecoveryCheckIn>> loadRecoveryCheckIns() async {
    final prefs = await SharedPreferences.getInstance();
    final values = prefs.getStringList(_recoveryKey) ?? const [];
    final result = <RecoveryCheckIn>[];
    for (final value in values) {
      try {
        result.add(
          RecoveryCheckIn.fromMap(
            Map<String, dynamic>.from(jsonDecode(value) as Map),
          ),
        );
      } catch (_) {}
    }
    result.sort((a, b) => b.date.compareTo(a.date));
    return result;
  }

  Future<void> saveRecoveryCheckIn(RecoveryCheckIn checkIn) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await loadRecoveryCheckIns();
    final day = DateTime(checkIn.date.year, checkIn.date.month, checkIn.date.day);
    existing.removeWhere((item) {
      final itemDay = DateTime(item.date.year, item.date.month, item.date.day);
      return itemDay == day;
    });
    existing.insert(0, checkIn);
    await prefs.setStringList(
      _recoveryKey,
      existing.take(90).map((item) => jsonEncode(item.toMap())).toList(),
    );
  }
}
