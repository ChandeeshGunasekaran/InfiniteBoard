import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  static late SharedPreferences _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // --- USER DETAILS ---
  static String get userName => _prefs.getString('userName') ?? 'Creator';
  static Future<void> setUserName(String name) async =>
      await _prefs.setString('userName', name);

  static String get userEmail =>
      _prefs.getString('userEmail') ?? 'creator@infiniteboard.io';
  static Future<void> setUserEmail(String email) async =>
      await _prefs.setString('userEmail', email);

  // --- SETTINGS ---
  static bool get focusMode => _prefs.getBool('focusMode') ?? false;
  static Future<void> setFocusMode(bool val) async =>
      await _prefs.setBool('focusMode', val);

  static bool get reminders => _prefs.getBool('reminders') ?? true;
  static Future<void> setReminders(bool val) async =>
      await _prefs.setBool('reminders', val);

  // --- STREAK ENGINE ---
  static int get currentStreak => _prefs.getInt('currentStreak') ?? 0;

  static Future<void> updateStreak() async {
    String today = DateTime.now().toIso8601String().substring(0, 10);
    String lastActive = _prefs.getString('lastActiveDate') ?? '';

    if (lastActive == today) return;

    if (lastActive.isNotEmpty) {
      DateTime lastDate = DateTime.parse(lastActive);
      DateTime currentDate = DateTime.parse(today);
      if (currentDate.difference(lastDate).inDays == 1) {
        await _prefs.setInt('currentStreak', currentStreak + 1);
      } else {
        await _prefs.setInt('currentStreak', 1);
      }
    } else {
      await _prefs.setInt('currentStreak', 1);
    }

    await _prefs.setString('lastActiveDate', today);
  }

  // --- NEW: 7-DAY REAL HISTORY ENGINE ---
  static int get todayElements {
    String today = DateTime.now().toIso8601String().substring(0, 10);
    String lastDate = _prefs.getString('elementsDate') ?? '';

    if (lastDate != today) {
      _prefs.setInt('todayElements', 0);
      _prefs.setString('elementsDate', today);
      return 0;
    }
    return _prefs.getInt('todayElements') ?? 0;
  }

  // Pulls the historical ledger from local storage
  static Map<String, int> get velocityHistory {
    String historyStr = _prefs.getString('velocityHistory') ?? '{}';
    try {
      Map<String, dynamic> decoded = jsonDecode(historyStr);
      return decoded.map((key, value) => MapEntry(key, value as int));
    } catch (e) {
      return {};
    }
  }

  static Future<void> incrementTodayElements() async {
    String today = DateTime.now().toIso8601String().substring(0, 10);

    // 1. Update the dashboard goal counter
    int current = todayElements;
    await _prefs.setInt('todayElements', current + 1);

    // 2. Log it permanently in the history dictionary for the chart
    Map<String, int> history = velocityHistory;
    history[today] = (history[today] ?? 0) + 1;
    await _prefs.setString('velocityHistory', jsonEncode(history));
  }
}
