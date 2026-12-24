import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fixed event names prevent accidental recording of Quran text, location,
/// search queries, reminder content, or other free-form user data.
enum ProductEvent {
  appOpened,
  tabHome,
  tabMushaf,
  tabPrayer,
  tabMore,
  mushafOpened,
  mushafContinueReading,
  mushafSurahOpened,
  mushafPageViewed,
  mushafCommentaryOpened,
  mushafAboutOpened,
  surahSearchUsed,
  prayerCityChanged,
  prayerCalculationChanged,
  prayerAlertChanged,
  adhanTested,
  prayerLogged,
  khatmaStarted,
  khatmaPortionDone,
  dhikrStripChanged,
  setupFinished,
  prayerWidgetSettingsOpened,
  prayerWidgetOptionChanged,
  prayerWidgetIstighfarCounted,
  qiblahOpened,
  azkarOpened,
  azkarCategoryOpened,
  azkarCounted,
  tasbeehOpened,
  tasbeehCounted,
  tasbeehDhikrChanged,
  remindersOpened,
  reminderAdded,
  reminderRemoved,
  languageChanged,
  languageSettingsOpened,
  privacyOpened,
}

/// Consent-based, on-device product analytics. Stores daily event totals for
/// at most 30 days. No event payloads, identifiers, or network calls.
class ProductAnalytics extends ChangeNotifier {
  ProductAnalytics._();
  static final ProductAnalytics instance = ProductAnalytics._();

  static const _consentKey = 'product_analytics_enabled_v1';
  static const _countsKey = 'product_analytics_counts_v1';
  final Map<String, int> _counts = {};
  Future<void> _pendingWrite = Future.value();
  SharedPreferences? _prefs;
  bool _enabled = false;

  bool get enabled => _enabled;
  Map<String, int> get counts => Map.unmodifiable(_counts);

  Future<void> initialize() async {
    _prefs ??= await SharedPreferences.getInstance();
    _enabled = _prefs!.getBool(_consentKey) ?? false;
    _counts.clear();
    if (_enabled) {
      var needsCleanup = false;
      try {
        final saved = jsonDecode(_prefs!.getString(_countsKey) ?? '{}');
        if (saved is Map) {
          for (final entry in saved.entries) {
            if (entry.key is String &&
                entry.value is int &&
                (entry.value as int) > 0 &&
                _validKey(entry.key as String)) {
              _counts[entry.key as String] = entry.value as int;
            } else {
              needsCleanup = true;
            }
          }
        } else {
          needsCleanup = true;
        }
      } catch (_) {
        // Corrupt local telemetry must never disrupt the app.
        needsCleanup = true;
      }
      final beforePrune = _counts.length;
      _prune();
      if (_counts.length != beforePrune || needsCleanup) {
        await _prefs!.setString(_countsKey, jsonEncode(_counts));
      }
    }
    notifyListeners();
  }

  Future<void> setEnabled(bool value) async {
    _prefs ??= await SharedPreferences.getInstance();
    _enabled = value;
    if (!value) _counts.clear();
    await _pendingWrite;
    await _prefs!.setBool(_consentKey, value);
    if (!value) await _prefs!.remove(_countsKey);
    notifyListeners();
  }

  void track(ProductEvent event) {
    if (!_enabled) return;
    final day = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    final key = '$day/${event.name}';
    _counts.update(key, (value) => value + 1, ifAbsent: () => 1);
    _prune();
    _pendingWrite = _pendingWrite.then((_) async {
      await _prefs?.setString(_countsKey, jsonEncode(_counts));
    }).catchError((Object error) {
      debugPrint('Could not persist local analytics: $error');
    });
    notifyListeners();
  }

  String reportJson() => const JsonEncoder.withIndent('  ').convert({
        'schema': 1,
        'scope': 'on_device_daily_totals',
        'counts': _counts,
      });

  Future<void> flush() => _pendingWrite;

  void _prune() {
    final now = DateTime.now().toUtc();
    final firstDay = now.subtract(const Duration(days: 29));
    final cutoff = firstDay.toIso8601String().substring(0, 10);
    final today = now.toIso8601String().substring(0, 10);
    _counts.removeWhere((key, _) =>
        !_validKey(key) ||
        key.substring(0, 10).compareTo(cutoff) < 0 ||
        key.substring(0, 10).compareTo(today) > 0);
  }

  bool _validKey(String key) {
    final parts = key.split('/');
    return parts.length == 2 &&
        RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(parts.first) &&
        ProductEvent.values.any((event) => event.name == parts.last);
  }
}
