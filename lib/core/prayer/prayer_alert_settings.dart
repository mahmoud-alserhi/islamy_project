import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrayerAlertSettings extends ChangeNotifier {
  bool dailyAdhan = false;
  bool duha = false;
  bool qiyam = false;
  bool firstFajr = false;
  int qiyamHour = 3;
  int qiyamMinute = 0;
  int firstFajrLeadMinutes = 60;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    dailyAdhan = prefs.getBool('alert_daily_adhan') ?? false;
    duha = prefs.getBool('alert_duha') ?? false;
    qiyam = prefs.getBool('alert_qiyam') ?? false;
    firstFajr = prefs.getBool('alert_first_fajr') ?? false;
    qiyamHour = prefs.getInt('alert_qiyam_hour') ?? 3;
    qiyamMinute = prefs.getInt('alert_qiyam_minute') ?? 0;
    firstFajrLeadMinutes = prefs.getInt('alert_first_fajr_lead') ?? 60;
    notifyListeners();
  }

  Future<void> setDailyAdhan(bool value) async {
    dailyAdhan = value;
    notifyListeners();
    await (await SharedPreferences.getInstance())
        .setBool('alert_daily_adhan', value);
  }

  Future<void> setDuha(bool value) async {
    duha = value;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setBool('alert_duha', value);
  }

  Future<void> setQiyam(bool value) async {
    qiyam = value;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setBool('alert_qiyam', value);
  }

  Future<void> setFirstFajr(bool value) async {
    firstFajr = value;
    notifyListeners();
    await (await SharedPreferences.getInstance())
        .setBool('alert_first_fajr', value);
  }

  Future<void> setQiyamTime(int hour, int minute) async {
    qiyamHour = hour;
    qiyamMinute = minute;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('alert_qiyam_hour', hour);
    await prefs.setInt('alert_qiyam_minute', minute);
    notifyListeners();
  }

  Future<void> setFirstFajrLead(int minutes) async {
    firstFajrLeadMinutes = minutes;
    await (await SharedPreferences.getInstance())
        .setInt('alert_first_fajr_lead', minutes);
    notifyListeners();
  }
}

final prayerAlertSettings = PrayerAlertSettings();
