import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'adhan_plan.dart';

enum AdhanVoice { qatami, short }

class PrayerAlertSettings extends ChangeNotifier {
  bool dailyAdhan = false;
  bool duha = false;
  bool qiyam = false;
  bool firstFajr = false;
  int qiyamHour = 3;
  int qiyamMinute = 0;
  int firstFajrLeadMinutes = 60;

  final Set<PrayerSlot> _mutedPrayers = {};
  int preReminderMinutes = 0;
  AdhanVoice voice = AdhanVoice.qatami;

  /// Rings through silent mode, the way an alarm clock does.
  bool ringInSilentMode = true;

  bool morningAzkar = false;
  bool eveningAzkar = false;
  bool sleepAzkar = false;
  bool fridayKahf = false;
  bool khatmaReminder = false;

  /// The evening before Mondays, Thursdays, white days, Arafah and Ashura.
  bool fasting = false;

  /// Forty-five minutes before Fajr, in Ramadan only.
  bool suhoor = false;
  int khatmaHour = 20;
  int khatmaMinute = 0;

  bool get anyEnabled =>
      dailyAdhan ||
      duha ||
      qiyam ||
      firstFajr ||
      morningAzkar ||
      eveningAzkar ||
      sleepAzkar ||
      fridayKahf ||
      khatmaReminder ||
      fasting ||
      suhoor;

  bool isPrayerEnabled(PrayerSlot slot) => !_mutedPrayers.contains(slot);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    dailyAdhan = prefs.getBool('alert_daily_adhan') ?? false;
    duha = prefs.getBool('alert_duha') ?? false;
    qiyam = prefs.getBool('alert_qiyam') ?? false;
    firstFajr = prefs.getBool('alert_first_fajr') ?? false;
    qiyamHour = prefs.getInt('alert_qiyam_hour') ?? 3;
    qiyamMinute = prefs.getInt('alert_qiyam_minute') ?? 0;
    firstFajrLeadMinutes = prefs.getInt('alert_first_fajr_lead') ?? 60;
    final muted = prefs.getStringList('alert_muted_prayers') ?? const [];
    _mutedPrayers
      ..clear()
      ..addAll(PrayerSlot.values.where((slot) => muted.contains(slot.name)));
    preReminderMinutes = prefs.getInt('alert_pre_reminder') ?? 0;
    voice = prefs.getString('alert_voice') == AdhanVoice.short.name
        ? AdhanVoice.short
        : AdhanVoice.qatami;
    ringInSilentMode = prefs.getBool('alert_ring_in_silent') ?? true;
    morningAzkar = prefs.getBool('alert_morning_azkar') ?? false;
    eveningAzkar = prefs.getBool('alert_evening_azkar') ?? false;
    sleepAzkar = prefs.getBool('alert_sleep_azkar') ?? false;
    fridayKahf = prefs.getBool('alert_friday_kahf') ?? false;
    khatmaReminder = prefs.getBool('alert_khatma') ?? false;
    fasting = prefs.getBool('alert_fasting') ?? false;
    suhoor = prefs.getBool('alert_suhoor') ?? false;
    khatmaHour = prefs.getInt('alert_khatma_hour') ?? 20;
    khatmaMinute = prefs.getInt('alert_khatma_minute') ?? 0;
    notifyListeners();
  }

  Future<void> _saveBool(String key, bool value) async {
    notifyListeners();
    await (await SharedPreferences.getInstance()).setBool(key, value);
  }

  Future<void> _saveInt(String key, int value) async {
    notifyListeners();
    await (await SharedPreferences.getInstance()).setInt(key, value);
  }

  Future<void> setDailyAdhan(bool value) =>
      _saveBool('alert_daily_adhan', dailyAdhan = value);
  Future<void> setDuha(bool value) => _saveBool('alert_duha', duha = value);
  Future<void> setQiyam(bool value) => _saveBool('alert_qiyam', qiyam = value);
  Future<void> setFirstFajr(bool value) =>
      _saveBool('alert_first_fajr', firstFajr = value);
  Future<void> setMorningAzkar(bool value) =>
      _saveBool('alert_morning_azkar', morningAzkar = value);
  Future<void> setEveningAzkar(bool value) =>
      _saveBool('alert_evening_azkar', eveningAzkar = value);
  Future<void> setSleepAzkar(bool value) =>
      _saveBool('alert_sleep_azkar', sleepAzkar = value);
  Future<void> setFridayKahf(bool value) =>
      _saveBool('alert_friday_kahf', fridayKahf = value);
  Future<void> setKhatmaReminder(bool value) =>
      _saveBool('alert_khatma', khatmaReminder = value);
  Future<void> setFasting(bool value) =>
      _saveBool('alert_fasting', fasting = value);
  Future<void> setSuhoor(bool value) =>
      _saveBool('alert_suhoor', suhoor = value);
  Future<void> setRingInSilentMode(bool value) =>
      _saveBool('alert_ring_in_silent', ringInSilentMode = value);
  Future<void> setPreReminder(int minutes) =>
      _saveInt('alert_pre_reminder', preReminderMinutes = minutes);
  Future<void> setFirstFajrLead(int minutes) =>
      _saveInt('alert_first_fajr_lead', firstFajrLeadMinutes = minutes);

  Future<void> setPrayerEnabled(PrayerSlot slot, bool enabled) async {
    enabled ? _mutedPrayers.remove(slot) : _mutedPrayers.add(slot);
    notifyListeners();
    await (await SharedPreferences.getInstance()).setStringList(
        'alert_muted_prayers', [for (final slot in _mutedPrayers) slot.name]);
  }

  Future<void> setVoice(AdhanVoice value) async {
    voice = value;
    notifyListeners();
    await (await SharedPreferences.getInstance())
        .setString('alert_voice', value.name);
  }

  Future<void> setQiyamTime(int hour, int minute) async {
    await _saveInt('alert_qiyam_hour', qiyamHour = hour);
    await _saveInt('alert_qiyam_minute', qiyamMinute = minute);
  }

  Future<void> setKhatmaTime(int hour, int minute) async {
    await _saveInt('alert_khatma_hour', khatmaHour = hour);
    await _saveInt('alert_khatma_minute', khatmaMinute = minute);
  }
}

final prayerAlertSettings = PrayerAlertSettings();
