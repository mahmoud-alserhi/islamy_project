import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Gps extends GeolocatorPlatform {
  Position? fix;
  bool enabled = true;

  @override
  Future<bool> isLocationServiceEnabled() async => enabled;
  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;
  @override
  Future<Position?> getLastKnownPosition(
          {bool forceLocationManager = false}) async =>
      null;
  @override
  Future<Position> getCurrentPosition(
          {LocationSettings? locationSettings}) async =>
      fix ?? (throw StateError('no fix'));
}

Position _at(double latitude, double longitude) => Position(
    latitude: latitude,
    longitude: longitude,
    timestamp: DateTime(2026),
    accuracy: 10,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('losing GPS keeps the prayer times and the place', () async {
    // Regression: a missing fix used to erase the times, and the adhan with them.
    SharedPreferences.setMockInitialValues({});
    final gps = _Gps()..fix = _at(31.5017, 34.4668);
    GeolocatorPlatform.instance = gps;
    final service = PrayerService();
    await service.refresh();
    final fajr = service.schedule!.entries.first.time;

    gps.fix = null;
    await service.refresh();
    expect(service.schedule!.entries.first.time, fajr);
    expect(service.locationIssue, isNull);

    gps.enabled = false;
    final reopened = PrayerService();
    await reopened.refresh();
    expect(reopened.schedule!.entries.first.time, fajr);
    expect(reopened.place!.latitude, 31.5017);

    gps
      ..enabled = true
      ..fix = _at(21.4225, 39.8262);
    await reopened.refresh();
    expect(reopened.place!.latitude, 21.4225);
    expect(reopened.schedule!.entries.first.time, isNot(fajr));
    service.dispose();
    reopened.dispose();
  });

  test('without any known place the reason is reported', () async {
    SharedPreferences.setMockInitialValues({});
    GeolocatorPlatform.instance = _Gps()..enabled = false;
    final service = PrayerService();
    await service.refresh();
    expect(service.schedule, isNull);
    expect(service.locationIssue, PrayerLocationIssue.servicesDisabled);
    service.dispose();
  });
}
