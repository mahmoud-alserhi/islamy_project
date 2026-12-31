import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' as intl;
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/hijri/hijri_day.dart';
import 'package:islamy/core/prayer/prayer_alert_settings.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/color_resource.dart';
import 'package:islamy/core/widgets/readable_content.dart';
import 'package:islamy/core/widgets/settings_card.dart';
import 'package:islamy/features/prayer/presentation/pages/adhan_settings_page.dart';

const _gregorianAr = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

String _gregorian(DateTime date, bool ar) => ar
    ? '${date.day} ${_gregorianAr[date.month - 1]} ${date.year}'
    : intl.DateFormat('d MMM y').format(date);

class HijriCalendarPage extends StatefulWidget {
  const HijriCalendarPage({super.key, this.now});
  final DateTime Function()? now;

  @override
  State<HijriCalendarPage> createState() => _HijriCalendarPageState();
}

class _HijriCalendarPageState extends State<HijriCalendarPage> {
  late final DateTime _now = widget.now?.call() ?? DateTime.now();
  late int _year = HijriDay.of(_now).year;
  late int _month = HijriDay.of(_now).month;

  bool get _ar => Get.locale?.languageCode == 'ar';
  String _t(String ar, String en) => _ar ? ar : en;

  void _move(int by) => setState(() {
        final index = _year * 12 + _month - 1 + by;
        if (index < HijriDay.firstYear * 12 ||
            index >= (HijriDay.lastYear + 1) * 12) {
          return;
        }
        _year = index ~/ 12;
        _month = index % 12 + 1;
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(_t('التقويم الهجري', 'Hijri calendar'))),
        body: AnimatedBuilder(
          animation: Listenable.merge([hijriSettings, prayerAlertSettings]),
          builder: (context, _) => ReadableContent(
            child: ListView(padding: const EdgeInsets.all(18), children: [
              SettingsCard(children: [_monthHeader(context), _grid(context)]),
              _occasions(context),
              SettingsCard(title: _t('الصيام', 'Fasting'), children: [
                SwitchListTile.adaptive(
                  title: Text(_t(
                      'ذكّرني بصيام التطوع', 'Remind me of voluntary fasts')),
                  subtitle: Text(_t(
                      'مساء ما قبل الاثنين والخميس والأيام البيض وعرفة وعاشوراء',
                      'The evening before Mondays, Thursdays, white days, Arafah and Ashura')),
                  value: prayerAlertSettings.fasting,
                  onChanged: (value) => changeAlert(
                      context, value, prayerAlertSettings.setFasting),
                ),
                SwitchListTile.adaptive(
                  title: Text(_t('أيقظني للسحور في رمضان',
                      'Remind me of suhoor in Ramadan')),
                  subtitle: Text(
                      _t('قبل الفجر بـ45 دقيقة', '45 minutes before Fajr')),
                  value: prayerAlertSettings.suhoor,
                  onChanged: (value) => changeAlert(
                      context, value, prayerAlertSettings.setSuhoor),
                ),
              ]),
              SettingsCard(
                  title: _t('مطابقة رؤية بلدك', 'Match your local sighting'),
                  children: [
                    ChoiceRow<int>(
                      title: _t('قدّم التاريخ أو أخّره بالأيام',
                          'Move the date by days'),
                      values: const [-2, -1, 0, 1, 2],
                      selected: hijriSettings.offset,
                      label: (days) =>
                          '\u2066${days > 0 ? '+' : ''}$days\u2069',
                      onSelected: (days) async {
                        await hijriSettings.setOffset(days);
                        // Ramadan and fasting reminders follow the Hijri date.
                        await prayerService.refresh();
                      },
                    ),
                  ]),
              Text(
                  _t('التقويم حسب أم القرى، وقد يختلف عن إعلان بلدك يومًا أو يومين.',
                      'Based on Umm al-Qura; your country may differ by a day or two.'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
        ),
      );

  Widget _monthHeader(BuildContext context) {
    final first = HijriDay(_year, _month, 1).gregorian;
    final last =
        HijriDay(_year, _month, HijriDay.daysIn(_year, _month)).gregorian;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
      child: Row(children: [
        IconButton(
            tooltip: _t('الشهر السابق', 'Previous month'),
            onPressed: () => _move(-1),
            icon: const Icon(Icons.chevron_left_rounded)),
        Expanded(
          child: Column(children: [
            Text('${hijriMonthName(_month, _ar)} $_year',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
            Text('${_gregorian(first, _ar)} – ${_gregorian(last, _ar)}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
        IconButton(
            tooltip: _t('الشهر التالي', 'Next month'),
            onPressed: () => _move(1),
            icon: const Icon(Icons.chevron_right_rounded)),
      ]),
    );
  }

  Widget _grid(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    // The week starts on Saturday in Arabic calendars and Sunday in English.
    final weekStart = _ar ? DateTime.saturday : DateTime.sunday;
    final names = _ar
        ? const ['سبت', 'أحد', 'اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة']
        : const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final days = HijriDay.daysIn(_year, _month);
    final lead =
        (HijriDay(_year, _month, 1).gregorian.weekday - weekStart + 7) % 7;
    final rows = ((lead + days) / 7).ceil();
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 14),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Column(children: [
          Row(children: [
            for (final name in names)
              Expanded(
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(name, style: text.bodySmall)),
              ),
          ]),
          const SizedBox(height: 6),
          for (var row = 0; row < rows; row++)
            Row(children: [
              for (var column = 0; column < 7; column++)
                Expanded(
                    child: _day(
                        context, row * 7 + column - lead + 1, days, colors)),
            ]),
        ]),
      ),
    );
  }

  Widget _day(BuildContext context, int day, int days, ColorScheme colors) {
    if (day < 1 || day > days) return const SizedBox(height: 50);
    final hijri = HijriDay(_year, _month, day);
    final date = hijri.gregorian;
    final today = daysBetween(_now, date) == 0;
    final occasion = HijriOccasion.on(hijri);
    final ink = today ? colors.onPrimary : colors.onSurface;
    return Semantics(
      label: [
        hijri.text(_ar),
        _gregorian(date, _ar),
        if (today) _t('اليوم', 'Today'),
        if (occasion != null) _ar ? occasion.ar : occasion.en,
        if (hijri.isWhiteDay && !hijri.isRamadan)
          _t('من الأيام البيض', 'White day'),
      ].join('، '),
      child: ExcludeSemantics(
        child: Container(
          height: 46,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: today
                ? colors.primary
                : occasion != null
                    ? colors.secondaryContainer
                    : null,
            borderRadius: BorderRadius.circular(12),
            border: hijri.isWhiteDay && !hijri.isRamadan && !today
                ? Border.all(color: ColorResource.secondary)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('$day',
                  style: TextStyle(
                      height: 1.1,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: occasion != null && !today
                          ? colors.onSecondaryContainer
                          : ink)),
              Text('${date.day}',
                  style: TextStyle(
                      height: 1.1,
                      fontSize: 11,
                      color: today
                          ? colors.onPrimary
                          : occasion != null
                              ? colors.onSecondaryContainer
                              : colors.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _occasions(BuildContext context) {
    final upcoming = [
      for (final occasion in HijriOccasion.values)
        (occasion, occasion.nextFrom(_now)),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    return SettingsCard(title: _t('المناسبات القادمة', 'Coming up'), children: [
      for (final (occasion, date) in upcoming.take(5))
        ListTile(
          leading: Icon(AppIcons.calendar,
              color: Theme.of(context).colorScheme.primary),
          title: Text(_ar ? occasion.ar : occasion.en),
          subtitle: Text(_gregorian(date, _ar)),
          trailing: Text(inDaysText(daysBetween(_now, date), _ar),
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          onTap: () => setState(() {
            final hijri = HijriDay.of(date);
            _year = hijri.year;
            _month = hijri.month;
          }),
        ),
    ]);
  }
}
