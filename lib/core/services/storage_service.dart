import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/user_profile.dart';

/// Handles all persistent data storage using SharedPreferences.
/// Singleton pattern – access via [StorageService()].
class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  // ─── Keys ─────────────────────────────────────────────────────────────────
  static const String _profileKey       = 'user_profile_v2';
  static const String _totalSessionsKey = 'total_sessions';
  static const String _totalMinutesKey  = 'total_minutes';
  static const String _dailyLogsKey     = 'daily_logs';
  static const String _moodLogsKey      = 'mood_logs';
  static const String _rewardStarsKey   = 'reward_stars';

  // ─── User Profile ──────────────────────────────────────────────────────────
  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, json.encode(profile.toMap()));
  }

  Future<UserProfile?> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_profileKey);
    if (str == null) return null;
    try {
      final map = Map<String, dynamic>.from(json.decode(str) as Map);
      return UserProfile.fromMap(map);
    } catch (_) {
      return null;
    }
  }

  // ─── Session Stats ─────────────────────────────────────────────────────────
  Future<void> recordSession(int durationMinutes) async {
    final prefs = await SharedPreferences.getInstance();
    final newTotal   = (prefs.getInt(_totalSessionsKey) ?? 0) + 1;
    final newMinutes = (prefs.getInt(_totalMinutesKey)  ?? 0) + durationMinutes;
    await prefs.setInt(_totalSessionsKey, newTotal);
    await prefs.setInt(_totalMinutesKey,  newMinutes);

    // Update daily log
    final dateKey      = _todayKey();
    final dailyLogsStr = prefs.getString(_dailyLogsKey) ?? '{}';
    final dailyLogs    = Map<String, dynamic>.from(json.decode(dailyLogsStr) as Map);
    dailyLogs[dateKey] = (dailyLogs[dateKey] as int? ?? 0) + 1;
    await prefs.setString(_dailyLogsKey, json.encode(dailyLogs));
  }

  Future<int> getTotalSessions() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_totalSessionsKey) ?? 0;
  }

  Future<int> getTotalMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_totalMinutesKey) ?? 0;
  }

  // ─── Daily Logs (for weekly chart) ────────────────────────────────────────
  Future<Map<String, int>> getDailyLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final str   = prefs.getString(_dailyLogsKey) ?? '{}';
    final raw   = Map<String, dynamic>.from(json.decode(str) as Map);
    return raw.map((k, v) => MapEntry(k, (v as num).toInt()));
  }

  // ─── Mood Logs ─────────────────────────────────────────────────────────────
  Future<void> saveMoodLog(String dateKey, String emoji) async {
    final prefs = await SharedPreferences.getInstance();
    final str   = prefs.getString(_moodLogsKey) ?? '{}';
    final logs  = Map<String, dynamic>.from(json.decode(str) as Map);
    logs[dateKey] = emoji;
    await prefs.setString(_moodLogsKey, json.encode(logs));
  }

  Future<Map<String, String>> getMoodLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final str   = prefs.getString(_moodLogsKey) ?? '{}';
    final raw   = Map<String, dynamic>.from(json.decode(str) as Map);
    return raw.map((k, v) => MapEntry(k, v.toString()));
  }

  // ─── Reward Stars ──────────────────────────────────────────────────────────
  Future<int> getRewardStars() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_rewardStarsKey) ?? 0;
  }

  Future<void> incrementRewardStars() async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_rewardStarsKey) ?? 0;
    await prefs.setInt(_rewardStarsKey, current + 1);
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────
  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  String dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  // ─── Full Reset ────────────────────────────────────────────────────────────
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
