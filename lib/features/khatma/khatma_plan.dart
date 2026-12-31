import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const mushafPages = 604;

/// A plan to finish the Quran in a chosen number of days.
///
/// Today's portion runs from the first unread page to where the plan should
/// be by tonight, so a missed day is shared out instead of being lost.
class KhatmaPlan extends ChangeNotifier {
  KhatmaPlan({DateTime Function()? now}) : _now = now ?? DateTime.now;
  final DateTime Function() _now;

  static const durations = [7, 10, 15, 30, 60, 90];

  int days = 0;
  int pagesRead = 0;
  int completed = 0;
  DateTime? startedOn;

  bool get active => startedOn != null && days > 0;
  bool get finished => active && pagesRead >= mushafPages;
  int get nextPage => min(pagesRead + 1, mushafPages);
  double get progress => pagesRead / mushafPages;

  static DateTime _day(DateTime time) =>
      DateTime.utc(time.year, time.month, time.day);

  /// 1 on the first day.
  int get dayNumber =>
      active ? max(1, _day(_now()).difference(_day(startedOn!)).inDays + 1) : 0;
  int get daysLeft => max(0, days - dayNumber + 1);

  /// The last page to read by the end of today.
  int get todayTarget => active
      ? min(mushafPages, (mushafPages * min(dayNumber, days) / days).ceil())
      : 0;
  int get pagesLeftToday => max(0, todayTarget - pagesRead);
  bool get doneToday => active && pagesLeftToday == 0;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    days = prefs.getInt('khatma_days') ?? 0;
    pagesRead = (prefs.getInt('khatma_pages_read') ?? 0).clamp(0, mushafPages);
    completed = prefs.getInt('khatma_completed') ?? 0;
    startedOn = DateTime.tryParse(prefs.getString('khatma_started_on') ?? '');
    notifyListeners();
  }

  Future<void> start(int days, {int fromPage = 1}) async {
    this.days = days;
    pagesRead = fromPage.clamp(1, mushafPages) - 1;
    startedOn = _day(_now());
    await _save();
  }

  Future<void> stop() async {
    days = 0;
    pagesRead = 0;
    startedOn = null;
    await _save();
  }

  /// Counts [page] when it is the next unread one, so flipping around the
  /// mushaf does not move the plan.
  Future<void> pageTurned(int page) async {
    if (!active || finished || page != pagesRead + 1) return;
    await _advance(page);
  }

  Future<void> finishToday() async {
    if (active && !doneToday) await _advance(todayTarget);
  }

  Future<void> _advance(int page) async {
    pagesRead = page;
    if (finished) completed++;
    await _save();
  }

  Future<void> _save() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('khatma_days', days);
    await prefs.setInt('khatma_pages_read', pagesRead);
    await prefs.setInt('khatma_completed', completed);
    final started = startedOn;
    if (started == null) {
      await prefs.remove('khatma_started_on');
    } else {
      await prefs.setString('khatma_started_on', started.toIso8601String());
    }
  }
}

final khatmaPlan = KhatmaPlan();
