import 'package:flutter/foundation.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Umm al-Qura dates, moved by the days the user sets to match the moon
/// sighting announced where they live.
class HijriSettings extends ChangeNotifier {
  static const limit = 2;
  int offset = 0;

  Future<void> load() async {
    offset =
        ((await SharedPreferences.getInstance()).getInt('hijri_offset') ?? 0)
            .clamp(-limit, limit);
    notifyListeners();
  }

  Future<void> setOffset(int value) async {
    offset = value.clamp(-limit, limit);
    notifyListeners();
    await (await SharedPreferences.getInstance())
        .setInt('hijri_offset', offset);
  }
}

final hijriSettings = HijriSettings();

const _monthsAr = [
  'محرّم',
  'صفر',
  'ربيع الأول',
  'ربيع الآخر',
  'جمادى الأولى',
  'جمادى الآخرة',
  'رجب',
  'شعبان',
  'رمضان',
  'شوّال',
  'ذو القعدة',
  'ذو الحجة',
];
const _monthsEn = [
  'Muharram',
  'Safar',
  "Rabi' al-Awwal",
  "Rabi' al-Thani",
  'Jumada al-Awwal',
  'Jumada al-Thani',
  'Rajab',
  "Sha'ban",
  'Ramadan',
  'Shawwal',
  "Dhu al-Qi'dah",
  'Dhu al-Hijjah',
];

String hijriMonthName(int month, bool arabic) =>
    (arabic ? _monthsAr : _monthsEn)[month - 1];

class HijriDay {
  const HijriDay(this.year, this.month, this.day);

  /// The Hijri date on the calendar day of [date], with the user's correction.
  factory HijriDay.of(DateTime date) {
    final hijri = HijriCalendar.fromDate(
        DateTime(date.year, date.month, date.day + hijriSettings.offset));
    return HijriDay(hijri.hYear, hijri.hMonth, hijri.hDay);
  }

  final int year, month, day;

  static const firstYear = 1357;
  static const lastYear = 1499;

  static int daysIn(int year, int month) =>
      HijriCalendar().getDaysInMonth(year, month);

  DateTime get gregorian {
    final date = HijriCalendar().hijriToGregorian(year, month, day);
    return DateTime(date.year, date.month, date.day - hijriSettings.offset);
  }

  bool get isRamadan => month == 9;

  /// Fasting is not allowed on the two Eids and the three days after Adha.
  bool get fastingForbidden =>
      (month == 10 && day == 1) || (month == 12 && day >= 10 && day <= 13);

  bool get isWhiteDay => day >= 13 && day <= 15 && !fastingForbidden;

  String text(bool arabic) => arabic
      ? '$day ${hijriMonthName(month, true)} $year هـ'
      : '$day ${hijriMonthName(month, false)} $year AH';

  @override
  bool operator ==(Object other) =>
      other is HijriDay &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);
}

/// Days whose Hijri date is agreed upon; disputed anniversaries are left out.
enum HijriOccasion {
  newYear(1, 1, 'رأس السنة الهجرية', 'Hijri new year'),
  ashura(1, 10, 'عاشوراء', 'Ashura'),
  ramadan(9, 1, 'أول رمضان', 'Ramadan begins'),
  lastTen(9, 21, 'العشر الأواخر', 'The last ten nights'),
  fitr(10, 1, 'عيد الفطر', 'Eid al-Fitr'),
  dhulHijjah(12, 1, 'عشر ذي الحجة', 'First ten of Dhu al-Hijjah'),
  arafah(12, 9, 'يوم عرفة', 'Day of Arafah'),
  adha(12, 10, 'عيد الأضحى', 'Eid al-Adha');

  const HijriOccasion(this.month, this.day, this.ar, this.en);
  final int month, day;
  final String ar, en;

  static HijriOccasion? on(HijriDay date) {
    for (final occasion in values) {
      if (occasion.month == date.month && occasion.day == date.day) {
        return occasion;
      }
    }
    return null;
  }

  /// The next time this falls on or after [from].
  DateTime nextFrom(DateTime from) {
    final today = DateTime(from.year, from.month, from.day);
    final year = HijriDay.of(from).year;
    final date = HijriDay(year, month, day).gregorian;
    return date.isBefore(today)
        ? HijriDay(year + 1, month, day).gregorian
        : date;
  }
}

/// Whole calendar days between two dates, whatever daylight saving does.
int daysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day)
        .difference(DateTime.utc(from.year, from.month, from.day))
        .inDays;

String inDaysText(int days, bool arabic) {
  if (!arabic) {
    return switch (days) {
      0 => 'Today',
      1 => 'Tomorrow',
      _ => 'In $days days'
    };
  }
  return switch (days) {
    0 => 'اليوم',
    1 => 'غدًا',
    2 => 'بعد يومين',
    <= 10 => 'بعد $days أيام',
    _ => 'بعد $days يومًا',
  };
}
