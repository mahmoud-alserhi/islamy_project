import 'package:flutter_test/flutter_test.dart';
import 'package:islamy/core/prayer/prayer_alert_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('daily adhan starts off and keeps the explicit choice', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = PrayerAlertSettings();
    await settings.load();
    expect(settings.dailyAdhan, isFalse);

    await settings.setDailyAdhan(true);
    final reopened = PrayerAlertSettings();
    await reopened.load();
    expect(reopened.dailyAdhan, isTrue);

    await reopened.setDailyAdhan(false);
    final disabled = PrayerAlertSettings();
    await disabled.load();
    expect(disabled.dailyAdhan, isFalse);
  });
}
