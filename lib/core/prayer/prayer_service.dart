import 'dart:io';
import 'dart:async';
import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'adhan_notifications.dart';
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
];

enum PrayerCalculationMethod {
  muslimWorldLeague,
  ummAlQura,
  egyptian,
  northAmerica,
  dubai,
  karachi;

  CalculationParameters get parameters => switch (this) {
        muslimWorldLeague => CalculationMethodParameters.muslimWorldLeague(),
        ummAlQura => CalculationMethodParameters.ummAlQura(),
        egyptian => CalculationMethodParameters.egyptian(),
        northAmerica => CalculationMethodParameters.northAmerica(),
        dubai => CalculationMethodParameters.dubai(),
        karachi => CalculationMethodParameters.karachi(),
      };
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
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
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
  String? error;
  PrayerLocationIssue? locationIssue;
  int? manualCity;
  PrayerCalculationMethod calculationMethod =
      PrayerCalculationMethod.muslimWorldLeague;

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
    final storedCity = prefs.getInt('manual_prayer_city');
    manualCity = storedCity != null &&
            storedCity >= 0 &&
            storedCity < prayerCities.length
        ? storedCity
        : null;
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

  Future<void> refresh(
      {bool requestLocationPermission = false,
      bool requestNotificationPermission = false}) async {
    locationIssue = null;
    final alertsEnabled = prayerAlertSettings.dailyAdhan ||
        prayerAlertSettings.duha ||
        prayerAlertSettings.qiyam ||
        prayerAlertSettings.firstFajr;
    try {
      if (!alertsEnabled) {
        await AdhanNotifications.clearPending();
      } else if (requestNotificationPermission) {
        await AdhanNotifications.initialize(requestPermission: true);
      }
    } catch (notificationError) {
      debugPrint('Adhan notification setup failed: $notificationError');
    }
    try {
      double latitude, longitude;
      String nameAr, nameEn;
      tz.Location zone;
      final deviceTimezone = manualCity == null;
      if (manualCity != null) {
        final city = prayerCities[manualCity!];
        latitude = city.latitude;
        longitude = city.longitude;
        nameAr = city.ar;
        nameEn = city.en;
        zone = tz.getLocation(city.timezone);
      } else {
        final enabled = await Geolocator.isLocationServiceEnabled();
        if (!enabled) {
          locationIssue = PrayerLocationIssue.servicesDisabled;
          throw StateError('Location service is disabled');
        }
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied &&
            requestLocationPermission) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          locationIssue = permission == LocationPermission.deniedForever
              ? PrayerLocationIssue.permissionPermanentlyDenied
              : PrayerLocationIssue.permissionDenied;
          throw StateError('Location permission was denied');
        }
        final position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.medium,
                timeLimit: Duration(seconds: 15)));
        latitude = position.latitude;
        longitude = position.longitude;
        nameAr = 'موقعي الحالي';
        nameEn = 'Current location';
        zone = tz.local;
      }
      final date = deviceTimezone ? DateTime.now() : tz.TZDateTime.now(zone);
      final parameters = calculationMethod.parameters;
      final times = PrayerTimes(
          coordinates: Coordinates(latitude, longitude),
          date: date,
          calculationParameters: parameters);
      final tomorrow = deviceTimezone
          ? DateTime(date.year, date.month, date.day + 1)
          : tz.TZDateTime(zone, date.year, date.month, date.day + 1);
      final tomorrowFajr = PrayerTimes(
        coordinates: Coordinates(latitude, longitude),
        date: tomorrow,
        calculationParameters: parameters,
      ).fajr;
      schedule = PrayerSchedule([
        PrayerEntry('الفجر', 'Fajr', times.fajr),
        PrayerEntry('الشروق', 'Sunrise', times.sunrise, adhan: false),
        PrayerEntry('الظهر', 'Dhuhr', times.dhuhr),
        PrayerEntry('العصر', 'Asr', times.asr),
        PrayerEntry('المغرب', 'Maghrib', times.maghrib),
        PrayerEntry('العشاء', 'Isha', times.isha),
      ], nameAr, nameEn, zone, deviceTimezone, tomorrowFajr);
      _lastNextPrayerTime = schedule!.next.time;
      error = null;
      notifyListeners();
      await _updateWidget();
      try {
        if (alertsEnabled) {
          await AdhanNotifications.schedule(
            latitude: latitude,
            longitude: longitude,
            timezone: zone,
            deviceTimezone: deviceTimezone,
            arabic: (Get.locale ?? Get.deviceLocale)?.languageCode == 'ar',
            dailyAdhan: prayerAlertSettings.dailyAdhan,
            calculationParameters: parameters,
          );
        }
      } catch (notificationError) {
        debugPrint('Adhan notification scheduling failed: $notificationError');
      }
    } catch (exception) {
      schedule = null;
      _lastNextPrayerTime = null;
      locationIssue ??= PrayerLocationIssue.unavailable;
      error = exception.toString();
      notifyListeners();
      await _updateWidget();
    }
  }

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
