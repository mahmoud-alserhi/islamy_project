import 'dart:io';
import 'dart:async';
import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'adhan_notifications.dart';
import 'adhan_plan.dart';
import 'prayer_alert_settings.dart';

class PrayerCity {
  const PrayerCity(
      this.ar, this.en, this.latitude, this.longitude, this.timezone);
  final String ar, en, timezone;
  final double latitude, longitude;
}

const prayerCities = <PrayerCity>[
  PrayerCity('مكة المكرمة', 'Makkah', 21.4225, 39.8262, 'Asia/Riyadh'),
  PrayerCity('المدينة المنورة', 'Madinah', 24.5247, 39.5692, 'Asia/Riyadh'),
  PrayerCity('الرياض', 'Riyadh', 24.7136, 46.6753, 'Asia/Riyadh'),
  PrayerCity('القدس', 'Jerusalem', 31.7683, 35.2137, 'Asia/Jerusalem'),
  PrayerCity('القاهرة', 'Cairo', 30.0444, 31.2357, 'Africa/Cairo'),
  PrayerCity('دبي', 'Dubai', 25.2048, 55.2708, 'Asia/Dubai'),
  PrayerCity('عمان', 'Amman', 31.9539, 35.9106, 'Asia/Amman'),
  PrayerCity('إسطنبول', 'Istanbul', 41.0082, 28.9784, 'Europe/Istanbul'),
  PrayerCity('لندن', 'London', 51.5072, -0.1276, 'Europe/London'),
  PrayerCity('نيويورك', 'New York', 40.7128, -74.0060, 'America/New_York'),
  // Stored by index: add new cities at the end.
  PrayerCity('غزة', 'Gaza', 31.5017, 34.4668, 'Asia/Gaza'),
  PrayerCity('خان يونس', 'Khan Yunis', 31.3462, 34.3063, 'Asia/Gaza'),
  PrayerCity('رام الله', 'Ramallah', 31.9038, 35.2034, 'Asia/Hebron'),
  PrayerCity('نابلس', 'Nablus', 32.2211, 35.2544, 'Asia/Hebron'),
  PrayerCity('الخليل', 'Hebron', 31.5326, 35.0998, 'Asia/Hebron'),
  PrayerCity('جدة', 'Jeddah', 21.4858, 39.1925, 'Asia/Riyadh'),
  PrayerCity('الدمام', 'Dammam', 26.4207, 50.0888, 'Asia/Riyadh'),
  PrayerCity('الدوحة', 'Doha', 25.2854, 51.5310, 'Asia/Qatar'),
  PrayerCity('الكويت', 'Kuwait City', 29.3759, 47.9774, 'Asia/Kuwait'),
  PrayerCity('المنامة', 'Manama', 26.2285, 50.5860, 'Asia/Bahrain'),
  PrayerCity('مسقط', 'Muscat', 23.5880, 58.3829, 'Asia/Muscat'),
  PrayerCity('أبوظبي', 'Abu Dhabi', 24.4539, 54.3773, 'Asia/Dubai'),
  PrayerCity('صنعاء', "Sana'a", 15.3694, 44.1910, 'Asia/Aden'),
  PrayerCity('بغداد', 'Baghdad', 33.3152, 44.3661, 'Asia/Baghdad'),
  PrayerCity('دمشق', 'Damascus', 33.5138, 36.2765, 'Asia/Damascus'),
  PrayerCity('بيروت', 'Beirut', 33.8938, 35.5018, 'Asia/Beirut'),
  PrayerCity('الإسكندرية', 'Alexandria', 31.2001, 29.9187, 'Africa/Cairo'),
  PrayerCity('الخرطوم', 'Khartoum', 15.5007, 32.5599, 'Africa/Khartoum'),
  PrayerCity('طرابلس', 'Tripoli', 32.8872, 13.1913, 'Africa/Tripoli'),
  PrayerCity('تونس', 'Tunis', 36.8065, 10.1815, 'Africa/Tunis'),
  PrayerCity('الجزائر', 'Algiers', 36.7538, 3.0588, 'Africa/Algiers'),
  PrayerCity(
      'الدار البيضاء', 'Casablanca', 33.5731, -7.5898, 'Africa/Casablanca'),
  PrayerCity('برلين', 'Berlin', 52.5200, 13.4050, 'Europe/Berlin'),
  PrayerCity('باريس', 'Paris', 48.8566, 2.3522, 'Europe/Paris'),
  PrayerCity(
      'كوالالمبور', 'Kuala Lumpur', 3.1390, 101.6869, 'Asia/Kuala_Lumpur'),
  PrayerCity('جاكرتا', 'Jakarta', -6.2088, 106.8456, 'Asia/Jakarta'),
  PrayerCity('كراتشي', 'Karachi', 24.8607, 67.0011, 'Asia/Karachi'),
  PrayerCity('تورنتو', 'Toronto', 43.6532, -79.3832, 'America/Toronto'),
];

enum PrayerCalculationMethod {
  muslimWorldLeague,
  ummAlQura,
  egyptian,
  northAmerica,
  dubai,
  karachi,
  gulf,
  kuwait,
  qatar,
  jordan,
  turkiye,
  morocco,
  algerian,
  tunisia,
  france,
  singapore,
  indonesian;

  CalculationParameters get parameters => switch (this) {
        muslimWorldLeague => CalculationMethodParameters.muslimWorldLeague(),
        ummAlQura => CalculationMethodParameters.ummAlQura(),
        egyptian => CalculationMethodParameters.egyptian(),
        northAmerica => CalculationMethodParameters.northAmerica(),
        dubai => CalculationMethodParameters.dubai(),
        karachi => CalculationMethodParameters.karachi(),
        gulf => CalculationMethodParameters.gulfRegion(),
        kuwait => CalculationMethodParameters.kuwait(),
        qatar => CalculationMethodParameters.qatar(),
        jordan => CalculationMethodParameters.jordan(),
        turkiye => CalculationMethodParameters.turkiye(),
        morocco => CalculationMethodParameters.morocco(),
        algerian => CalculationMethodParameters.algerian(),
        tunisia => CalculationMethodParameters.tunisia(),
        france => CalculationMethodParameters.france(),
        singapore => CalculationMethodParameters.singapore(),
        indonesian => CalculationMethodParameters.indonesian(),
      };
}

/// How Fajr and Isha are set where twilight lasts through summer nights.
enum HighLatitude { automatic, middle, seventh, angle }

/// The clock style chosen in the app; the phone's own style until then.
bool twelveHourClock = false;

String clockText(int hour, int minute) {
  final minutes = minute.toString().padLeft(2, '0');
  if (!twelveHourClock) return '${hour.toString().padLeft(2, '0')}:$minutes';
  final arabic = (Get.locale ?? Get.deviceLocale)?.languageCode == 'ar';
  final half = hour < 12 ? (arabic ? 'ص' : 'AM') : (arabic ? 'م' : 'PM');
  return '${hour % 12 == 0 ? 12 : hour % 12}:$minutes $half';
}

class PrayerEntry {
  const PrayerEntry(this.ar, this.en, this.time, {this.adhan = true});
  final String ar, en;
  final DateTime time;
  final bool adhan;
}

class PrayerSchedule {
  const PrayerSchedule(this.entries, this.locationAr, this.locationEn,
      this.timezone, this.deviceTimezone, this.tomorrowFajr);
  final List<PrayerEntry> entries;
  final String locationAr, locationEn;
  final tz.Location timezone;
  final bool deviceTimezone;
  final DateTime tomorrowFajr;

  /// The calendar day at the prayer location.
  DateTime localDate(DateTime now) =>
      deviceTimezone ? now.toLocal() : tz.TZDateTime.from(now, timezone);

  bool isForDate(DateTime now) {
    final currentDate =
        deviceTimezone ? now.toLocal() : tz.TZDateTime.from(now, timezone);
    final firstPrayerDate = deviceTimezone
        ? entries.first.time.toLocal()
        : tz.TZDateTime.from(entries.first.time, timezone);
    return currentDate.year == firstPrayerDate.year &&
        currentDate.month == firstPrayerDate.month &&
        currentDate.day == firstPrayerDate.day;
  }

  bool isTomorrow(DateTime time, DateTime now) {
    final current =
        deviceTimezone ? now.toLocal() : tz.TZDateTime.from(now, timezone);
    final candidate =
        deviceTimezone ? time.toLocal() : tz.TZDateTime.from(time, timezone);
    final tomorrow = DateTime(current.year, current.month, current.day + 1);
    return candidate.year == tomorrow.year &&
        candidate.month == tomorrow.month &&
        candidate.day == tomorrow.day;
  }

  PrayerEntry get next => nextAt(DateTime.now());

  PrayerEntry nextAt(DateTime now) {
    return entries.firstWhere((entry) => entry.adhan && entry.time.isAfter(now),
        orElse: () => PrayerEntry('الفجر', 'Fajr', tomorrowFajr));
  }

  String format(DateTime time) {
    final local =
        deviceTimezone ? time.toLocal() : tz.TZDateTime.from(time, timezone);
    return clockText(local.hour, local.minute);
  }
}

enum PrayerLocationIssue {
  servicesDisabled,
  permissionDenied,
  permissionPermanentlyDenied,
  unavailable,
}

class PrayerService extends ChangeNotifier with WidgetsBindingObserver {
  late final Timer _refreshTimer;
  final DateTime Function() _now;
  DateTime? _lastNextPrayerTime;
  bool _initialized = false;
  bool _observingLifecycle = false;
  PrayerService({DateTime Function()? now}) : _now = now ?? DateTime.now {
    tzdata.initializeTimeZones();
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      final current = schedule;
      if (current == null) return;
      final now = _now();
      if (!current.isForDate(now)) {
        unawaited(refresh());
      } else {
        final nextTime = current.nextAt(now).time;
        if (nextTime != _lastNextPrayerTime) {
          _lastNextPrayerTime = nextTime;
          notifyListeners();
          unawaited(_updateWidget());
        }
      }
    });
  }

  @override
  void dispose() {
    if (_observingLifecycle) WidgetsBinding.instance.removeObserver(this);
    _refreshTimer.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _initialized) {
      unawaited(refresh());
    }
  }

  PrayerSchedule? schedule;

  /// Where the current times are for; the Qiblah direction uses it too.
  AlertPlace? place;
  String? error;
  PrayerLocationIssue? locationIssue;
  int? manualCity;
  PrayerCalculationMethod calculationMethod =
      PrayerCalculationMethod.muslimWorldLeague;

  /// Asr when the shadow is twice the object, as the Hanafi school holds.
  bool hanafiAsr = false;
  HighLatitude highLatitude = HighLatitude.automatic;
  final Map<PrayerSlot, int> _minutes = {};

  /// Minutes added to one prayer to match the local mosque.
  int minutesFor(PrayerSlot slot) => _minutes[slot] ?? 0;
  static const minutesLimit = 30;

  CalculationParameters parametersAt(double latitude) =>
      calculationMethod.parameters.copyWith(
        madhab: hanafiAsr ? Madhab.hanafi : Madhab.shafi,
        highLatitudeRule: switch (highLatitude) {
          HighLatitude.automatic => latitude.abs() > 48
              ? HighLatitudeRule.seventhOfTheNight
              : HighLatitudeRule.middleOfTheNight,
          HighLatitude.middle => HighLatitudeRule.middleOfTheNight,
          HighLatitude.seventh => HighLatitudeRule.seventhOfTheNight,
          HighLatitude.angle => HighLatitudeRule.twilightAngle,
        },
        adjustments: {
          Prayer.fajr: minutesFor(PrayerSlot.fajr),
          Prayer.sunrise: 0,
          Prayer.dhuhr: minutesFor(PrayerSlot.dhuhr),
          Prayer.asr: minutesFor(PrayerSlot.asr),
          Prayer.maghrib: minutesFor(PrayerSlot.maghrib),
          Prayer.isha: minutesFor(PrayerSlot.isha),
        },
      );

  Future<void> setHanafiAsr(bool value) async {
    hanafiAsr = value;
    await (await SharedPreferences.getInstance())
        .setBool('prayer_hanafi_asr', value);
    await refresh();
  }

  Future<void> setHighLatitude(HighLatitude value) async {
    highLatitude = value;
    await (await SharedPreferences.getInstance())
        .setString('prayer_high_latitude', value.name);
    await refresh();
  }

  Future<void> setMinutes(PrayerSlot slot, int minutes) async {
    _minutes[slot] = minutes.clamp(-minutesLimit, minutesLimit);
    await (await SharedPreferences.getInstance())
        .setInt('prayer_minutes_${slot.name}', _minutes[slot]!);
    await refresh();
  }

  Future<void> setTwelveHourClock(bool value) async {
    twelveHourClock = value;
    await (await SharedPreferences.getInstance()).setBool('clock_12h', value);
    notifyListeners();
    await _updateWidget();
  }

  Future<void> initialize() async {
    if (!_observingLifecycle) {
      WidgetsFlutterBinding.ensureInitialized();
      WidgetsBinding.instance.addObserver(this);
      _observingLifecycle = true;
    }
    final prefs = await SharedPreferences.getInstance();
    final storedMethod = prefs.getString('prayer_calculation_method');
    calculationMethod = PrayerCalculationMethod.values.firstWhere(
        (method) => method.name == storedMethod,
        orElse: () => PrayerCalculationMethod.muslimWorldLeague);
    hanafiAsr = prefs.getBool('prayer_hanafi_asr') ?? false;
    highLatitude = HighLatitude.values.firstWhere(
        (rule) => rule.name == prefs.getString('prayer_high_latitude'),
        orElse: () => HighLatitude.automatic);
    for (final slot in PrayerSlot.values) {
      _minutes[slot] = (prefs.getInt('prayer_minutes_${slot.name}') ?? 0)
          .clamp(-minutesLimit, minutesLimit);
    }
    twelveHourClock = prefs.getBool('clock_12h') ??
        !WidgetsBinding.instance.platformDispatcher.alwaysUse24HourFormat;
    final storedCity = prefs.getInt('manual_prayer_city');
    manualCity = storedCity != null &&
            storedCity >= 0 &&
            storedCity < prayerCities.length
        ? storedCity
        : null;
    unawaited(AdhanNotifications.clearLegacyAndroidAlerts().catchError(
        (Object error) => debugPrint('Old alerts were not cleared: $error')));
    await refresh(requestLocationPermission: false);
    _initialized = true;
  }

  Future<void> chooseCity(int? index) async {
    manualCity = index;
    final prefs = await SharedPreferences.getInstance();
    if (index == null) {
      await prefs.remove('manual_prayer_city');
    } else {
      await prefs.setInt('manual_prayer_city', index);
    }
    await refresh(requestLocationPermission: index == null);
  }

  Future<void> chooseCalculationMethod(PrayerCalculationMethod method) async {
    calculationMethod = method;
    await (await SharedPreferences.getInstance())
        .setString('prayer_calculation_method', method.name);
    await refresh();
  }

  /// Rebuilds the times and re-plans every alert.
  ///
  /// A known location is used at once, so slow or missing GPS never leaves the
  /// user without prayer times or without an adhan.
  Future<void> refresh({bool requestLocationPermission = false}) async {
    locationIssue = null;
    final city = manualCity;
    if (city != null) {
      final chosen = prayerCities[city];
      await _apply(
          AlertPlace(chosen.latitude, chosen.longitude,
              tz.getLocation(chosen.timezone),
              deviceTimezone: false),
          chosen.ar,
          chosen.en);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final latitude = prefs.getDouble('last_latitude');
    final longitude = prefs.getDouble('last_longitude');
    final known = latitude != null && longitude != null;
    if (known) await _applyDevice(latitude, longitude);
    try {
      final position = await _locate(requestLocationPermission);
      if (manualCity != null) return;
      // A few hundred metres change nothing; only a real move is re-planned.
      if (known &&
          Geolocator.distanceBetween(
                  latitude, longitude, position.latitude, position.longitude) <
              1000) {
        return;
      }
      await prefs.setDouble('last_latitude', position.latitude);
      await prefs.setDouble('last_longitude', position.longitude);
      await _applyDevice(position.latitude, position.longitude);
    } catch (exception) {
      if (known) {
        debugPrint('Using the last known location: $exception');
        locationIssue = null;
        return;
      }
      locationIssue ??= PrayerLocationIssue.unavailable;
      error = exception.toString();
      place = null;
      schedule = null;
      _lastNextPrayerTime = null;
      notifyListeners();
      await _updateWidget();
      // Azkar and khatma reminders do not depend on a location.
      await _planAlerts();
    }
  }

  Future<void> _applyDevice(double latitude, double longitude) => _apply(
      AlertPlace(latitude, longitude, tz.local, deviceTimezone: true),
      'موقعي الحالي',
      'Current location');

  Future<Position> _locate(bool requestPermission) async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      locationIssue = PrayerLocationIssue.servicesDisabled;
      throw StateError('Location service is disabled');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && requestPermission) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      locationIssue = permission == LocationPermission.deniedForever
          ? PrayerLocationIssue.permissionPermanentlyDenied
          : PrayerLocationIssue.permissionDenied;
      throw StateError('Location permission was denied');
    }
    try {
      return await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 15)));
    } on TimeoutException {
      // Indoors a fresh fix may never come; the city rarely changed since.
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return last;
      rethrow;
    }
  }

  Future<void> _apply(AlertPlace place, String nameAr, String nameEn) async {
    final parameters = parametersAt(place.latitude);
    final now = _now();
    final date = place.deviceTimezone
        ? now.toLocal()
        : tz.TZDateTime.from(now, place.timezone);
    final tomorrow = place.deviceTimezone
        ? DateTime(date.year, date.month, date.day + 1)
        : tz.TZDateTime(place.timezone, date.year, date.month, date.day + 1);
    PrayerTimes timesOn(DateTime day) => PrayerTimes(
        coordinates: Coordinates(place.latitude, place.longitude),
        date: day,
        calculationParameters: parametersOn(parameters, day));
    final times = timesOn(date);
    this.place = place;
    schedule = PrayerSchedule([
      PrayerEntry('الفجر', 'Fajr', times.fajr),
      PrayerEntry('الشروق', 'Sunrise', times.sunrise, adhan: false),
      PrayerEntry('الظهر', 'Dhuhr', times.dhuhr),
      PrayerEntry('العصر', 'Asr', times.asr),
      PrayerEntry('المغرب', 'Maghrib', times.maghrib),
      PrayerEntry('العشاء', 'Isha', times.isha),
    ], nameAr, nameEn, place.timezone, place.deviceTimezone,
        timesOn(tomorrow).fajr);
    _lastNextPrayerTime = schedule!.nextAt(now).time;
    error = null;
    notifyListeners();
    await _updateWidget();
    await _planAlerts();
  }

  /// Sends the current plan to the phone. Call after any alert setting changes.
  Future<void> _planAlerts() async {
    try {
      await AdhanNotifications.replaceAll(
          planAlerts(
            place: place,
            parameters: parametersAt(place?.latitude ?? 0),
            settings: prayerAlertSettings,
            arabic: (Get.locale ?? Get.deviceLocale)?.languageCode == 'ar',
            now: DateTime.now(),
          ),
          prayerAlertSettings);
    } on MissingPluginException {
      // Desktop and tests have no alert engine.
    } catch (notificationError) {
      debugPrint('Alert planning failed: $notificationError');
    }
  }

  Future<void> alertsChanged() => _planAlerts();

  Future<void> _updateWidget() async {
    final current = schedule;
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
      return;
    }
    try {
      await HomeWidget.setAppGroupId('group.app.islamy.prayers');
      if (current == null) {
        for (final key in [
          'location_ar',
          'location_en',
          for (var i = 0; i <= 6; i++) ...[
            'prayer_${i}_ar',
            'prayer_${i}_en',
            'prayer_${i}_time',
            'prayer_${i}_epoch',
          ],
        ]) {
          await HomeWidget.saveWidgetData<Object>(key, null);
        }
        await HomeWidget.updateWidget(
            name: 'PrayerWidgetProvider', iOSName: 'PrayerWidget');
        if (Platform.isAndroid) {
          await HomeWidget.updateWidget(name: 'LockPrayerWidgetProvider');
        }
        return;
      }
      await HomeWidget.saveWidgetData<String>(
          'location_ar', current.locationAr);
      await HomeWidget.saveWidgetData<String>(
          'location_en', current.locationEn);
      await HomeWidget.saveWidgetData<String>(
          'next_prayer_ar', current.next.ar);
      await HomeWidget.saveWidgetData<String>(
          'next_prayer_en', current.next.en);
      await HomeWidget.saveWidgetData<String>(
          'next_prayer_time', current.format(current.next.time));
      for (var i = 0; i < current.entries.length; i++) {
        final entry = current.entries[i];
        await HomeWidget.saveWidgetData<String>('prayer_${i}_ar', entry.ar);
        await HomeWidget.saveWidgetData<String>('prayer_${i}_en', entry.en);
        await HomeWidget.saveWidgetData<String>(
            'prayer_${i}_time', current.format(entry.time));
        await HomeWidget.saveWidgetData<int>(
            'prayer_${i}_epoch', entry.time.millisecondsSinceEpoch);
      }
      await HomeWidget.saveWidgetData<String>('prayer_6_ar', 'الفجر');
      await HomeWidget.saveWidgetData<String>('prayer_6_en', 'Fajr');
      await HomeWidget.saveWidgetData<String>(
          'prayer_6_time', current.format(current.tomorrowFajr));
      await HomeWidget.saveWidgetData<int>(
          'prayer_6_epoch', current.tomorrowFajr.millisecondsSinceEpoch);
      await HomeWidget.updateWidget(
          name: 'PrayerWidgetProvider', iOSName: 'PrayerWidget');
      if (Platform.isAndroid) {
        await HomeWidget.updateWidget(name: 'LockPrayerWidgetProvider');
      }
    } catch (exception) {
      debugPrint('Prayer widget update failed: $exception');
    }
  }
}

final prayerService = PrayerService();
