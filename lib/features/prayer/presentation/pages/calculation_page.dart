import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/prayer/adhan_plan.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/widgets/app_disclosure_indicator.dart';
import 'package:islamy/core/widgets/readable_content.dart';
import 'package:islamy/core/widgets/settings_card.dart';

String calculationMethodName(PrayerCalculationMethod method, bool ar) =>
    switch (method) {
      PrayerCalculationMethod.muslimWorldLeague =>
        ar ? 'رابطة العالم الإسلامي' : 'Muslim World League',
      PrayerCalculationMethod.ummAlQura => ar ? 'أم القرى' : 'Umm Al-Qura',
      PrayerCalculationMethod.egyptian =>
        ar ? 'الهيئة المصرية العامة للمساحة' : 'Egyptian Survey',
      PrayerCalculationMethod.northAmerica =>
        ar ? 'الجمعية الإسلامية لأمريكا الشمالية' : 'North America (ISNA)',
      PrayerCalculationMethod.dubai => ar ? 'دبي' : 'Dubai',
      PrayerCalculationMethod.karachi => ar ? 'كراتشي' : 'Karachi',
      PrayerCalculationMethod.gulf => ar ? 'منطقة الخليج' : 'Gulf Region',
      PrayerCalculationMethod.kuwait => ar ? 'الكويت' : 'Kuwait',
      PrayerCalculationMethod.qatar => ar ? 'قطر' : 'Qatar',
      PrayerCalculationMethod.jordan => ar ? 'الأردن' : 'Jordan',
      PrayerCalculationMethod.turkiye =>
        ar ? 'تركيا (ديانت)' : 'Türkiye (Diyanet)',
      PrayerCalculationMethod.morocco => ar ? 'المغرب' : 'Morocco',
      PrayerCalculationMethod.algerian => ar ? 'الجزائر' : 'Algeria',
      PrayerCalculationMethod.tunisia => ar ? 'تونس' : 'Tunisia',
      PrayerCalculationMethod.france => ar ? 'فرنسا' : 'France',
      PrayerCalculationMethod.singapore => ar ? 'سنغافورة' : 'Singapore',
      PrayerCalculationMethod.indonesian => ar ? 'إندونيسيا' : 'Indonesia',
    };

/// Everything that moves the prayer times, with the result shown as it changes.
class CalculationPage extends StatelessWidget {
  const CalculationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    String t(String arabic, String english) => ar ? arabic : english;
    return Scaffold(
      appBar: AppBar(title: Text(t('حساب المواقيت', 'Prayer calculation'))),
      body: AnimatedBuilder(
        animation: prayerService,
        builder: (context, _) => ReadableContent(
          child: ListView(padding: const EdgeInsets.all(18), children: [
            SettingsCard(children: [
              ListTile(
                title: Text(t('طريقة الحساب', 'Calculation method')),
                subtitle: Text(
                    calculationMethodName(prayerService.calculationMethod, ar)),
                trailing: const AppDisclosureIndicator(),
                onTap: () => _chooseMethod(context, ar),
              ),
              SwitchListTile.adaptive(
                title: Text(t('العصر على المذهب الحنفي', 'Hanafi Asr')),
                subtitle: Text(t('يدخل العصر عندما يصير ظل الشيء مثليه',
                    'Asr begins when a shadow is twice its object')),
                value: prayerService.hanafiAsr,
                onChanged: prayerService.setHanafiAsr,
              ),
              SwitchListTile.adaptive(
                title: Text(t('نظام 12 ساعة', '12-hour clock')),
                subtitle: Text(clockText(16, 30)),
                value: twelveHourClock,
                onChanged: prayerService.setTwelveHourClock,
              ),
            ]),
            SettingsCard(
              title: t('مطابقة مسجدك', 'Match your mosque'),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                        t('قدّم أو أخّر كل صلاة بالدقائق. يتبعها الأذان أيضًا.',
                            'Move a prayer by a few minutes. The adhan follows.'),
                        style: Theme.of(context).textTheme.bodyMedium),
                  ),
                ),
                for (final slot in PrayerSlot.values) _minutes(slot, ar),
              ],
            ),
            SettingsCard(
              title: t('البلاد الشمالية', 'Far northern places'),
              children: [
                ChoiceRow<HighLatitude>(
                  title: t('الفجر والعشاء حين لا يغيب الشفق',
                      'Fajr and Isha when twilight never ends'),
                  values: HighLatitude.values,
                  selected: prayerService.highLatitude,
                  label: (rule) => switch (rule) {
                    HighLatitude.automatic => t('تلقائي', 'Automatic'),
                    HighLatitude.middle => t('نصف الليل', 'Middle of night'),
                    HighLatitude.seventh => t('سُبع الليل', 'One seventh'),
                    HighLatitude.angle => t('حسب الزاوية', 'By angle'),
                  },
                  onSelected: prayerService.setHighLatitude,
                ),
              ],
            ),
          ]),
        ),
      ),
    );
  }

  Widget _minutes(PrayerSlot slot, bool ar) {
    final minutes = prayerService.minutesFor(slot);
    final schedule = prayerService.schedule;
    final name = ar ? slot.ar : slot.en;
    void move(int by) => prayerService.setMinutes(slot, minutes + by);
    return ListTile(
      title: Text(name),
      subtitle: schedule == null
          ? null
          : Text(schedule.format(schedule.entries
              .firstWhere((entry) => entry.en == slot.en)
              .time)),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          tooltip: ar ? 'تقديم $name دقيقة' : '$name one minute earlier',
          onPressed:
              minutes > -PrayerService.minutesLimit ? () => move(-1) : null,
          icon: const Icon(Icons.remove_rounded),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 36),
          child: Text(
              minutes > 0 ? '\u2066+$minutes\u2069' : '\u2066$minutes\u2069',
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        ),
        IconButton(
          tooltip: ar ? 'تأخير $name دقيقة' : '$name one minute later',
          onPressed:
              minutes < PrayerService.minutesLimit ? () => move(1) : null,
          icon: const Icon(Icons.add_rounded),
        ),
      ]),
    );
  }

  Future<void> _chooseMethod(BuildContext context, bool ar) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: ListView(shrinkWrap: true, children: [
            ListTile(
              title:
                  Text(ar ? 'طريقة حساب الصلاة' : 'Prayer calculation method'),
              subtitle: Text(ar
                  ? 'قد تختلف المواقيت بحسب الجهة المعتمدة في بلدك.'
                  : 'Times can vary by the authority used in your region.'),
            ),
            for (final method in PrayerCalculationMethod.values)
              ListTile(
                title: Text(calculationMethodName(method, ar)),
                trailing: prayerService.calculationMethod == method
                    ? Icon(AppIcons.check)
                    : null,
                onTap: () {
                  Navigator.pop(sheetContext);
                  prayerService.chooseCalculationMethod(method);
                  ProductAnalytics.instance
                      .track(ProductEvent.prayerCalculationChanged);
                },
              ),
          ]),
        ),
      );
}
