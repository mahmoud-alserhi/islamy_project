import 'package:flutter_test/flutter_test.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('calculation method changes and persists Makkah prayer times', () async {
    SharedPreferences.setMockInitialValues({});
    final service = PrayerService();
    await service.chooseCity(0);
    final worldLeagueFajr = service.schedule!.entries.first.time;

    await service.chooseCalculationMethod(PrayerCalculationMethod.ummAlQura);
    final ummAlQuraFajr = service.schedule!.entries.first.time;
    expect(ummAlQuraFajr, isNot(worldLeagueFajr));

    final reopened = PrayerService();
    await reopened.initialize();
    expect(reopened.calculationMethod, PrayerCalculationMethod.ummAlQura);
    expect(reopened.manualCity, 0);
    expect(reopened.schedule!.entries.first.time, ummAlQuraFajr);
    service.dispose();
    reopened.dispose();
  });
}
