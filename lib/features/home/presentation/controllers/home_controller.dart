import 'dart:async';
import 'package:get/get.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/intl.dart';

class HomeController extends GetxController {
  HomeController({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  DateTime now() => _now();
  late final Timer _clockTimer;
  final greeting = ''.obs;
  final greetingArabic = ''.obs;
  final hijriDate = ''.obs;
  final hijriDateArabic = ''.obs;

  String greetingFor(bool arabic) =>
      arabic ? greetingArabic.value : greeting.value;

  String hijriDateFor(bool arabic) =>
      arabic ? hijriDateArabic.value : hijriDate.value;

  @override
  void onInit() {
    super.onInit();
    _refresh();
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
  }

  @override
  void onClose() {
    _clockTimer.cancel();
    super.onClose();
  }

  void _refresh() {
    final now = _now();
    greeting.value = now.hour < 12
        ? 'Good Morning'
        : now.hour < 17
            ? 'Good Afternoon'
            : 'Good Evening';
    greetingArabic.value = now.hour < 12 ? 'صباح الخير' : 'مساء الخير';

    final hijri = HijriCalendar.fromDate(now);
    const englishMonths = [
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
      "Dhu al-Hijjah",
    ];
    const arabicMonths = [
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
    hijriDate.value =
        '${DateFormat('EEE').format(now)}, ${hijri.hDay} ${englishMonths[hijri.hMonth - 1]}';
    hijriDateArabic.value =
        '${hijri.hDay} ${arabicMonths[hijri.hMonth - 1]} ${hijri.hYear} هـ';
  }
}
