import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'adhan_plan.dart';

/// Which of the five prayers the user marked as prayed, kept on this device.
class PrayerLog extends ChangeNotifier {
  static const _key = 'prayer_log_v1';
  static const _keepDays = 400;
  static const _all = 31;

  final Map<String, int> _days = {};

  static String _id(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  bool isPrayed(DateTime day, PrayerSlot slot) =>
      (_days[_id(day)] ?? 0) & (1 << slot.index) != 0;

  int countOn(DateTime day) =>
      PrayerSlot.values.where((slot) => isPrayed(day, slot)).length;

  /// Full days in a row. Today only adds to it, since it is not over yet.
  int streak(DateTime today) {
    var streak = _days[_id(today)] == _all ? 1 : 0;
    for (var back = 1; back <= _keepDays; back++) {
      final day = DateTime(today.year, today.month, today.day - back);
      if (_days[_id(day)] != _all) break;
      streak++;
    }
    return streak;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _days.clear();
    try {
      final saved = jsonDecode(prefs.getString(_key) ?? '{}');
      if (saved is Map) {
        for (final MapEntry(:key, :value) in saved.entries) {
          if (key is String && value is int) _days[key] = value & _all;
        }
      }
    } on FormatException {
      // Start again rather than block the home screen on damaged data.
    }
    notifyListeners();
  }

  Future<void> toggle(DateTime day, PrayerSlot slot) async {
    final id = _id(day);
    _days[id] = (_days[id] ?? 0) ^ (1 << slot.index);
    final oldest = _id(DateTime(day.year, day.month, day.day - _keepDays));
    _days.removeWhere((key, _) => key.compareTo(oldest) < 0);
    notifyListeners();
    await (await SharedPreferences.getInstance())
        .setString(_key, jsonEncode(_days));
  }
}

final prayerLog = PrayerLog();
