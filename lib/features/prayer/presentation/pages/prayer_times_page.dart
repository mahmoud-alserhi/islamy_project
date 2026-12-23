import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/widgets/readable_content.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import '../../../../core/prayer/prayer_service.dart';
import '../../../../core/prayer/adhan_notifications.dart';
import '../../../../core/prayer/prayer_alert_settings.dart';
import 'prayer_widget_settings_page.dart';

class PrayerTimesPage extends StatefulWidget {
  const PrayerTimesPage({super.key, this.now});
  final DateTime Function()? now;
  @override
  State<PrayerTimesPage> createState() => _PrayerTimesPageState();
}

class _PrayerTimesPageState extends State<PrayerTimesPage>
    with WidgetsBindingObserver {
  DateTime _now() => widget.now?.call() ?? DateTime.now();
  String _methodName(PrayerCalculationMethod method, bool ar) =>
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
      };
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        (prayerService.schedule == null ||
            !prayerService.schedule!.isForDate(_now()))) {
      unawaited(prayerService.refresh());
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(ar ? 'مواقيت الصلاة' : 'Prayer Times'),
        actions: [
          PopupMenuButton<String>(
            tooltip: ar ? 'خيارات الصلاة' : 'Prayer options',
            icon: Icon(AppIcons.more),
            onSelected: (value) {
              if (value == 'city') {
                _chooseCity(context, ar);
              } else if (value == 'alerts') {
                _alerts(context, ar);
              } else if (value == 'method') {
                _chooseCalculationMethod(context, ar);
              } else {
                ProductAnalytics.instance
                    .track(ProductEvent.prayerWidgetSettingsOpened);
                Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => const PrayerWidgetSettingsPage()));
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                  value: 'city',
                  child: Text(ar ? 'اختيار المدينة' : 'Choose city')),
              PopupMenuItem(
                  value: 'alerts',
                  child: Text(ar ? 'إعدادات التنبيه' : 'Alert settings')),
              PopupMenuItem(
                  value: 'method',
                  child: Text(ar ? 'طريقة الحساب' : 'Calculation method')),
              PopupMenuItem(
                  value: 'widgets',
                  child: Text(ar ? 'خيارات الويدجت' : 'Widget options')),
            ],
          ),
        ],
      ),
      body: AnimatedBuilder(
          animation: prayerService,
          builder: (context, _) {
            final schedule = prayerService.schedule;
            if (schedule == null) {
              final issue = prayerService.locationIssue;
              final settings = issue == PrayerLocationIssue.servicesDisabled ||
                  issue == PrayerLocationIssue.permissionPermanentlyDenied;
              final description = switch (issue) {
                PrayerLocationIssue.servicesDisabled => ar
                    ? 'خدمات الموقع متوقفة. فعّلها من إعدادات الجهاز أو اختر مدينة.'
                    : 'Location Services are off. Enable them in Settings or choose a city.',
                PrayerLocationIssue.permissionPermanentlyDenied => ar
                    ? 'أذونات الموقع مرفوضة. اسمح بها من إعدادات التطبيق أو اختر مدينة.'
                    : 'Location access is denied. Allow it in app settings or choose a city.',
                PrayerLocationIssue.permissionDenied => ar
                    ? 'لم يُسمح بالوصول إلى الموقع. يمكنك المحاولة مجددًا أو اختيار مدينة.'
                    : 'Location access was denied. Try again or choose a city.',
                PrayerLocationIssue.unavailable => ar
                    ? 'تعذّر تحديد موقعك الآن. حاول مجددًا أو اختر مدينة.'
                    : 'Your location is unavailable right now. Try again or choose a city.',
                null => ar
                    ? 'استخدم موقعك أو اختر مدينة لعرض أوقات دقيقة.'
                    : 'Use your location or choose a city to see accurate times.',
              };
              return LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 24),
                      child: ConstrainedBox(
                          constraints: BoxConstraints(
                              minHeight: constraints.maxHeight - 48),
                          child: Center(
                              child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 480),
                                  child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CircleAvatar(
                                            radius: 36,
                                            backgroundColor: Theme.of(context)
                                                .colorScheme
                                                .primary
                                                .withValues(alpha: .1),
                                            child: Icon(
                                                AppIcons.location,
                                                size: 35,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary)),
                                        const SizedBox(height: 18),
                                        Text(
                                            ar
                                                ? 'مواقيت الصلاة لمدينتك'
                                                : 'Prayer times for your city',
                                            textAlign: TextAlign.center,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleLarge
                                                ?.copyWith(
                                                    fontWeight:
                                                        FontWeight.w700)),
                                        const SizedBox(height: 8),
                                        Text(description,
                                            textAlign: TextAlign.center,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium),
                                        const SizedBox(height: 24),
                                        SizedBox(
                                            width: double.infinity,
                                            child: FilledButton.icon(
                                                style: FilledButton.styleFrom(
                                                    minimumSize:
                                                        const Size.fromHeight(
                                                            48)),
                                                onPressed: () async {
                                                  if (issue ==
                                                      PrayerLocationIssue
                                                          .servicesDisabled) {
                                                    await Geolocator
                                                        .openLocationSettings();
                                                  } else if (issue ==
                                                      PrayerLocationIssue
                                                          .permissionPermanentlyDenied) {
                                                    await Geolocator
                                                        .openAppSettings();
                                                  } else {
                                                    await prayerService
                                                        .chooseCity(null);
                                                  }
                                                },
                                                icon: Icon(settings
                                                    ? AppIcons.settings
                                                    : AppIcons.myLocation),
                                                label: Text(settings
                                                    ? (ar
                                                        ? 'فتح الإعدادات'
                                                        : 'Open Settings')
                                                    : (ar
                                                        ? 'استخدم موقعي'
                                                        : 'Use my location')))),
                                        TextButton(
                                            style: TextButton.styleFrom(
                                                minimumSize:
                                                    const Size(44, 48)),
                                            onPressed: () =>
                                                _chooseCity(context, ar),
                                            child: Text(ar
                                                ? 'اختيار مدينة'
                                                : 'Choose a city')),
                                      ]))))));
            }
            final now = _now();
            final nextPrayer = schedule.nextAt(now);
            final nextIsTomorrow = schedule.isTomorrow(nextPrayer.time, now);
            return ReadableContent(
                child: ListView(padding: const EdgeInsets.all(20), children: [
              Text(ar ? schedule.locationAr : schedule.locationEn,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ar ? 'الصلاة القادمة' : 'Next prayer',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onPrimary)),
                    const SizedBox(height: 6),
                    Text(
                      '${ar ? nextPrayer.ar : nextPrayer.en}  ${schedule.format(nextPrayer.time)}',
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.onPrimary,
                          fontSize: 25,
                          fontWeight: FontWeight.w700),
                    ),
                    if (nextIsTomorrow)
                      Text(ar ? 'غدًا' : 'Tomorrow',
                          style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimary
                                  .withValues(alpha: .85))),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ...schedule.entries.map((entry) {
                final next = identical(entry, nextPrayer);
                return Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 12),
                    color: Theme.of(context).colorScheme.surface,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 18),
                        child: LayoutBuilder(builder: (context, constraints) {
                          final color = Theme.of(context).colorScheme.primary;
                          final symbol = Icon(
                              entry.adhan
                                  ? Icons.mosque_outlined
                                  : AppIcons.sun,
                              color: color);
                          final name = Text(ar ? entry.ar : entry.en,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w600));
                          final time = Text(schedule.format(entry.time),
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: color));
                          final marker = next
                              ? Icon(Icons.circle, size: 9, color: color)
                              : const SizedBox.shrink();
                          final stacked =
                              MediaQuery.textScalerOf(context).scale(18) > 26 ||
                                  constraints.maxWidth < 230;
                          if (stacked) {
                            return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(children: [
                                    symbol,
                                    const SizedBox(width: 16),
                                    Expanded(child: name),
                                    marker,
                                  ]),
                                  const SizedBox(height: 8),
                                  Align(
                                      alignment: AlignmentDirectional.centerEnd,
                                      child: time),
                                ]);
                          }
                          return Row(children: [
                            symbol,
                            const SizedBox(width: 16),
                            Expanded(child: name),
                            marker,
                            const SizedBox(width: 8),
                            time,
                          ]);
                        })));
              }),
              Text(
                  '${ar ? 'طريقة الحساب' : 'Method'}: ${_methodName(prayerService.calculationMethod, ar)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Theme.of(context).textTheme.bodyMedium?.color)),
            ]));
          }),
    );
  }

  Future<void> _chooseCalculationMethod(BuildContext context, bool ar) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title:
                  Text(ar ? 'طريقة حساب الصلاة' : 'Prayer calculation method'),
              subtitle: Text(ar
                  ? 'قد تختلف المواقيت بحسب الجهة المعتمدة في بلدك.'
                  : 'Times can vary by the authority used in your region.'),
            ),
            for (final method in PrayerCalculationMethod.values)
              ListTile(
                title: Text(_methodName(method, ar)),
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
          ],
        ),
      ),
    );
  }

  Future<void> _chooseCity(BuildContext context, bool ar) async {
    await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(
                child: ListView(
              shrinkWrap: true,
              children: [
                ListTile(
                    title: Text(ar
                        ? 'موقع الجهاز تلقائياً'
                        : 'Automatic device location'),
                    leading: Icon(AppIcons.myLocation),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      prayerService.chooseCity(null);
                      ProductAnalytics.instance
                          .track(ProductEvent.prayerCityChanged);
                    }),
                ...List.generate(
                    prayerCities.length,
                    (index) => ListTile(
                          title: Text(ar
                              ? prayerCities[index].ar
                              : prayerCities[index].en),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            prayerService.chooseCity(index);
                            ProductAnalytics.instance
                                .track(ProductEvent.prayerCityChanged);
                          },
                        )),
              ],
            )));
  }

  Future<void> _alerts(BuildContext context, bool ar) async {
    await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(
                child: AnimatedBuilder(
              animation: prayerAlertSettings,
              builder: (context, _) => ListView(shrinkWrap: true, children: [
                Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(ar ? 'تنبيهات الصلاة' : 'Prayer alerts',
                        style: Theme.of(context).textTheme.titleLarge)),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                        ar
                            ? 'تُجدَّد التنبيهات للأيام السبعة القادمة عند فتح التطبيق. افتحه كل أسبوع لاستمرار التنبيهات.'
                            : 'Alerts are renewed for the next seven days when you open the app. Open it weekly to keep them active.',
                        style: Theme.of(context).textTheme.bodyMedium)),
                SwitchListTile(
                    title: Text(ar ? 'الأذان اليومي' : 'Daily Adhan'),
                    subtitle: Text(ar
                        ? 'تنبيه عند دخول أوقات الصلوات الخمس'
                        : 'Alerts for the five daily prayers'),
                    value: prayerAlertSettings.dailyAdhan,
                    onChanged: (value) => _setAlert(value,
                        prayerAlertSettings.setDailyAdhan, sheetContext, ar)),
                SwitchListTile(
                    title: Text(ar ? 'تذكير صلاة الضحى' : 'Duha reminder'),
                    subtitle: Text(ar
                        ? 'بعد الشروق بـ25 دقيقة، بدون صوت'
                        : '25 minutes after sunrise, silent'),
                    value: prayerAlertSettings.duha,
                    onChanged: (value) => _setAlert(
                        value, prayerAlertSettings.setDuha, sheetContext, ar)),
                SwitchListTile(
                    title:
                        Text(ar ? 'تذكير قيام الليل' : 'Night prayer reminder'),
                    subtitle: Text(ar ? 'بدون صوت' : 'Silent reminder'),
                    value: prayerAlertSettings.qiyam,
                    onChanged: (value) => _setAlert(
                        value, prayerAlertSettings.setQiyam, sheetContext, ar)),
                ListTile(
                    title: Text(ar ? 'موعد قيام الليل' : 'Night prayer time'),
                    trailing: Text(
                        '${prayerAlertSettings.qiyamHour.toString().padLeft(2, '0')}:${prayerAlertSettings.qiyamMinute.toString().padLeft(2, '0')}'),
                    onTap: () async {
                      final time = await showTimePicker(
                          context: sheetContext,
                          initialTime: TimeOfDay(
                              hour: prayerAlertSettings.qiyamHour,
                              minute: prayerAlertSettings.qiyamMinute));
                      if (time != null) {
                        await prayerAlertSettings.setQiyamTime(
                            time.hour, time.minute);
                        await prayerService.refresh();
                      }
                    }),
                SwitchListTile(
                    title: Text(ar ? 'الأذان الأول للفجر' : 'First Fajr Adhan'),
                    subtitle:
                        Text(ar ? 'تنبيه أذان قصير' : 'Short Adhan alert'),
                    value: prayerAlertSettings.firstFajr,
                    onChanged: (value) => _setAlert(value,
                        prayerAlertSettings.setFirstFajr, sheetContext, ar)),
                ListTile(
                    title: Text(ar ? 'قبل الفجر بـ' : 'Before Fajr'),
                    trailing: DropdownButton<int>(
                        value: prayerAlertSettings.firstFajrLeadMinutes,
                        items: [30, 45, 60, 90]
                            .map((minutes) => DropdownMenuItem(
                                value: minutes,
                                child: Text(
                                    ar ? '$minutes دقيقة' : '$minutes min')))
                            .toList(),
                        onChanged: (value) async {
                          if (value != null) {
                            await prayerAlertSettings.setFirstFajrLead(value);
                            await prayerService.refresh();
                          }
                        })),
              ]),
            )));
  }

  Future<void> _setAlert(bool value, Future<void> Function(bool) save,
      BuildContext sheetContext, bool ar) async {
    if (value) {
      try {
        if (!await AdhanNotifications.requestAlertsPermission()) {
          if (sheetContext.mounted) {
            ScaffoldMessenger.of(sheetContext).showSnackBar(SnackBar(
                content: Text(ar
                    ? 'اسمح بإشعارات إسلامي من إعدادات الجهاز لتفعيل التنبيه.'
                    : 'Allow Islamy notifications in device settings to enable alerts.')));
          }
          return;
        }
      } catch (error) {
        debugPrint('Notification permission failed: $error');
        return;
      }
    }
    await save(value);
    await prayerService.refresh();
    ProductAnalytics.instance.track(ProductEvent.prayerAlertChanged);
  }
}
