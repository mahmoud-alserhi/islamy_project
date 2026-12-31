import 'package:adhan_dart/adhan_dart.dart';
import 'package:timezone/timezone.dart' as tz;

import '../hijri/hijri_day.dart';
import 'prayer_alert_settings.dart';

/// Alerts are planned this far ahead, so the adhan keeps ringing for weeks
/// even when the app stays closed.
const alertPlanDays = 45;

enum PrayerSlot {
  fajr('الفجر', 'Fajr'),
  dhuhr('الظهر', 'Dhuhr'),
  asr('العصر', 'Asr'),
  maghrib('المغرب', 'Maghrib'),
  isha('العشاء', 'Isha');

  const PrayerSlot(this.ar, this.en);
  final String ar, en;

  DateTime timeIn(PrayerTimes times) => switch (this) {
        fajr => times.fajr,
        dhuhr => times.dhuhr,
        asr => times.asr,
        maghrib => times.maghrib,
        isha => times.isha,
      };
}

enum AlertKind {
  adhan,
  beforePrayer,
  firstFajr,
  duha,
  qiyam,
  morningAzkar,
  eveningAzkar,
  sleepAzkar,
  kahf,
  khatma,
  fasting,
  suhoor,
}

/// Umm al-Qura sets Isha two hours after Maghrib in Ramadan, not ninety minutes.
CalculationParameters parametersOn(
        CalculationParameters parameters, DateTime day) =>
    parameters.method == CalculationMethod.ummAlQura &&
            HijriDay.of(day).isRamadan
        ? parameters.copyWith(ishaInterval: 120)
        : parameters;

/// Why fasting on [day] is recommended, or null when it is not.
String? voluntaryFast(DateTime day, bool arabic) {
  final hijri = HijriDay.of(day);
  if (hijri.isRamadan || hijri.fastingForbidden) return null;
  if (hijri.month == 12 && hijri.day == 9) {
    return arabic ? 'يوم عرفة' : 'the Day of Arafah';
  }
  if (hijri.month == 1 && hijri.day == 10) return arabic ? 'عاشوراء' : 'Ashura';
  if (hijri.isWhiteDay) return arabic ? 'الأيام البيض' : 'the white days';
  if (day.weekday == DateTime.monday) return arabic ? 'الاثنين' : 'Monday';
  if (day.weekday == DateTime.thursday) return arabic ? 'الخميس' : 'Thursday';
  return null;
}

class AlertPlace {
  const AlertPlace(this.latitude, this.longitude, this.timezone,
      {required this.deviceTimezone});
  final double latitude, longitude;
  final tz.Location timezone;
  final bool deviceTimezone;
}

class PlannedAlert {
  const PlannedAlert(this.kind, this.time, this.title, this.body);
  final AlertKind kind;
  final DateTime time;
  final String title, body;

  /// Whether the alert plays the adhan; every other alert is a quiet reminder.
  bool get adhan => kind == AlertKind.adhan || kind == AlertKind.firstFajr;

  Map<String, Object> toJson() => {
        'at': time.millisecondsSinceEpoch,
        'title': title,
        'body': body,
        'adhan': adhan,
        'kind': kind.name,
      };
}

/// Every alert the user asked for, in order, starting from [now].
///
/// Reminders tied to a prayer need a [place]; without one the azkar reminders
/// fall back to fixed hours and prayer alerts are left out.
List<PlannedAlert> planAlerts({
  required AlertPlace? place,
  required CalculationParameters parameters,
  required PrayerAlertSettings settings,
  required bool arabic,
  required DateTime now,
  int days = alertPlanDays,
}) {
  String t(String ar, String en) => arabic ? ar : en;
  final useDeviceClock = place == null || place.deviceTimezone;
  final today =
      useDeviceClock ? now.toLocal() : tz.TZDateTime.from(now, place.timezone);
  DateTime at(int day, int hour, int minute) => useDeviceClock
      ? DateTime(today.year, today.month, today.day + day, hour, minute)
      : tz.TZDateTime(place.timezone, today.year, today.month, today.day + day,
          hour, minute);

  final alerts = <PlannedAlert>[];
  void add(AlertKind kind, DateTime time, String title, String body) {
    if (time.isAfter(now)) alerts.add(PlannedAlert(kind, time, title, body));
  }

  // One extra day so a plan made after today's prayers still spans [days].
  for (var day = 0; day <= days; day++) {
    final times = place == null
        ? null
        : PrayerTimes(
            coordinates: Coordinates(place.latitude, place.longitude),
            date: at(day, 0, 0),
            calculationParameters: parametersOn(parameters, at(day, 12, 0)),
          );
    if (times != null) {
      if (settings.dailyAdhan) {
        for (final slot in PrayerSlot.values) {
          if (!settings.isPrayerEnabled(slot)) continue;
          final time = slot.timeIn(times);
          add(
              AlertKind.adhan,
              time,
              t('حان الآن وقت صلاة ${slot.ar}', 'It is time for ${slot.en}'),
              t('حيّ على الصلاة، حيّ على الفلاح', 'Come to prayer'));
          final lead = settings.preReminderMinutes;
          if (lead > 0) {
            add(
                AlertKind.beforePrayer,
                time.subtract(Duration(minutes: lead)),
                t('اقتربت صلاة ${slot.ar}', '${slot.en} is near'),
                t('بقي $lead ${lead <= 10 ? 'دقائق' : 'دقيقة'}، استعدّ للصلاة',
                    '$lead minutes left, get ready to pray'));
          }
        }
      }
      if (settings.firstFajr) {
        add(
            AlertKind.firstFajr,
            times.fajr
                .subtract(Duration(minutes: settings.firstFajrLeadMinutes)),
            t('الأذان الأول للفجر', 'First Fajr adhan'),
            t('الصلاة خير من النوم', 'Prayer is better than sleep'));
      }
      final duha = times.sunrise.add(const Duration(minutes: 25));
      if (settings.duha &&
          duha.isBefore(times.dhuhr.subtract(const Duration(minutes: 15)))) {
        add(AlertKind.duha, duha, t('صلاة الضحى', 'Duha prayer'),
            t('دخل وقت صلاة الضحى', 'The time for Duha has begun'));
      }
    }
    if (settings.fasting) {
      final reason = voluntaryFast(at(day + 1, 12, 0), arabic);
      if (reason != null) {
        add(
            AlertKind.fasting,
            at(day, 20, 0),
            t('صيام الغد', 'Fasting tomorrow'),
            t('غدًا $reason، نيّتك الليلة', 'Tomorrow is $reason'));
      }
    }
    if (settings.suhoor &&
        times != null &&
        HijriDay.of(at(day, 12, 0)).isRamadan) {
      add(
          AlertKind.suhoor,
          times.fajr.subtract(const Duration(minutes: 45)),
          t('وقت السحور', 'Time for suhoor'),
          t('بقي 45 دقيقة على الفجر', '45 minutes left until Fajr'));
    }
    if (settings.qiyam) {
      add(
          AlertKind.qiyam,
          at(day, settings.qiyamHour, settings.qiyamMinute),
          t('قيام الليل', 'Night prayer'),
          t('ركعتان في جوف الليل', 'Two rakaat in the quiet of the night'));
    }
    if (settings.morningAzkar) {
      add(
          AlertKind.morningAzkar,
          times?.fajr.add(const Duration(minutes: 30)) ?? at(day, 6, 30),
          t('أذكار الصباح', 'Morning azkar'),
          t('ابدأ يومك بذكر الله', 'Begin your day with remembrance'));
    }
    if (settings.eveningAzkar) {
      add(
          AlertKind.eveningAzkar,
          times?.asr.add(const Duration(minutes: 30)) ?? at(day, 16, 30),
          t('أذكار المساء', 'Evening azkar'),
          t('حصّن نفسك بأذكار المساء', 'Take a moment for evening azkar'));
    }
    if (settings.sleepAzkar) {
      add(
          AlertKind.sleepAzkar,
          at(day, 22, 30),
          t('أذكار النوم', 'Sleep azkar'),
          t('اختم يومك بذكر الله', 'End your day with remembrance'));
    }
    if (settings.fridayKahf && at(day, 12, 0).weekday == DateTime.friday) {
      add(
          AlertKind.kahf,
          at(day, 10, 0),
          t('سورة الكهف', 'Surat Al-Kahf'),
          t('جمعة مباركة، لا تنسَ سورة الكهف والصلاة على النبي ﷺ',
              'It is Friday: read Al-Kahf and send blessings on the Prophet ﷺ'));
    }
    if (settings.khatmaReminder) {
      add(
          AlertKind.khatma,
          at(day, settings.khatmaHour, settings.khatmaMinute),
          t('وردك من القرآن', 'Your Quran portion'),
          t('ورد اليوم بانتظارك لتكمل ختمتك',
              "Today's portion is waiting for you"));
    }
  }
  alerts.sort((a, b) => a.time.compareTo(b.time));
  final end = at(days, today.hour, today.minute);
  return alerts.where((alert) => alert.time.isBefore(end)).toList();
}

/// iOS drops local notifications past the 64 soonest, so keep a margin.
List<PlannedAlert> soonestForIos(List<PlannedAlert> alerts) =>
    alerts.take(60).toList();
