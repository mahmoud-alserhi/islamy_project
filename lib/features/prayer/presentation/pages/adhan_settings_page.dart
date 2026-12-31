import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/prayer/adhan_notifications.dart';
import 'package:islamy/core/prayer/adhan_plan.dart';
import 'package:islamy/core/prayer/prayer_alert_settings.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/color_resource.dart';
import 'package:islamy/core/widgets/readable_content.dart';
import 'package:islamy/core/widgets/settings_card.dart';

/// Turns an alert on, asking for notification permission first.
/// Returns whether the choice was saved.
Future<bool> changeAlert(
    BuildContext context, bool value, Future<void> Function(bool) save) async {
  final ar = Get.locale?.languageCode == 'ar';
  if (value) {
    try {
      if (!await AdhanNotifications.requestAlertsPermission()) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(ar
                  ? 'إشعارات إسلامي متوقفة، ولا يصل التنبيه بدونها.'
                  : 'Islamy notifications are off, and alerts need them.'),
              action: AdhanNotifications.supportsFullAdhan
                  ? SnackBarAction(
                      label: ar ? 'الإعدادات' : 'Settings',
                      onPressed: () => AdhanNotifications.openSettings(
                          AlertSettingsPage.notifications))
                  : null));
        }
        return false;
      }
    } on PlatformException catch (error) {
      debugPrint('Notification permission failed: $error');
      return false;
    }
  }
  await save(value);
  await prayerService.alertsChanged();
  ProductAnalytics.instance.track(ProductEvent.prayerAlertChanged);
  return true;
}

class AdhanSettingsPage extends StatefulWidget {
  const AdhanSettingsPage({super.key});
  @override
  State<AdhanSettingsPage> createState() => _AdhanSettingsPageState();
}

class _AdhanSettingsPageState extends State<AdhanSettingsPage>
    with WidgetsBindingObserver {
  AdhanStatus? _status;
  Timer? _poll;
  int _testIn = 0;

  bool get _ar => Get.locale?.languageCode == 'ar';
  String _t(String ar, String en) => _ar ? ar : en;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    if (_status?.playing ?? false) unawaited(AdhanNotifications.stop());
    super.dispose();
  }

  // Coming back from phone settings is when the readiness changes.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    try {
      final status = await AdhanNotifications.status();
      if (mounted) setState(() => _status = status);
    } on MissingPluginException {
      // The readiness check exists only on Android.
    }
  }

  void _watch({int countdown = 0}) {
    _testIn = countdown;
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_testIn > 0) setState(() => _testIn--);
      await _refresh();
      if (_testIn == 0 && !(_status?.playing ?? false) && timer.tick > 2) {
        timer.cancel();
      }
    });
  }

  Future<void> _togglePreview(AdhanVoice voice) async {
    if (_status?.playing ?? false) {
      await AdhanNotifications.stop();
    } else {
      await AdhanNotifications.preview(_ar, voice);
    }
    _watch();
  }

  Future<void> _test() async {
    const delay = 15;
    await AdhanNotifications.ringIn(const Duration(seconds: delay), _ar);
    ProductAnalytics.instance.track(ProductEvent.adhanTested);
    _watch(countdown: delay);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_t('الأذان والتنبيهات', 'Adhan and alerts'))),
      body: AnimatedBuilder(
        animation: prayerAlertSettings,
        builder: (context, _) {
          final settings = prayerAlertSettings;
          return ReadableContent(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
              children: [
                _adhan(settings),
                if (_status != null && settings.dailyAdhan)
                  _readiness(_status!),
                if (settings.dailyAdhan) _voice(settings),
                _quietReminders(settings),
                _nightPrayers(settings),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _switch(String title, String? subtitle, bool value,
          Future<void> Function(bool) save) =>
      SwitchListTile.adaptive(
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle),
        value: value,
        onChanged: (value) => changeAlert(context, value, save),
      );

  Widget _adhan(PrayerAlertSettings settings) {
    final schedule = prayerService.schedule;
    return SettingsCard(children: [
      _switch(
          _t('أذان الصلوات الخمس', 'Adhan for the five prayers'),
          _t('يرن في وقت كل صلاة حتى لو كان التطبيق مغلقًا',
              'Rings at each prayer even when the app is closed'),
          settings.dailyAdhan,
          settings.setDailyAdhan),
      if (settings.dailyAdhan) ...[
        if (schedule == null)
          ListTile(
            leading: const Icon(Icons.error_outline_rounded,
                color: ColorResource.error),
            title: Text(_t('حدّد مدينتك أولًا', 'Set your city first')),
            subtitle: Text(_t('لا يمكن حساب المواقيت بدون موقع.',
                'Prayer times need a location.')),
          ),
        for (final slot in PrayerSlot.values)
          SwitchListTile.adaptive(
            dense: true,
            title: Text(_ar ? slot.ar : slot.en,
                style: Theme.of(context).textTheme.bodyLarge),
            subtitle: schedule == null
                ? null
                : Text(schedule.format(schedule.entries
                    .firstWhere((entry) => entry.en == slot.en)
                    .time)),
            value: settings.isPrayerEnabled(slot),
            onChanged: (value) async {
              await settings.setPrayerEnabled(slot, value);
              await prayerService.alertsChanged();
            },
          ),
        ChoiceRow<int>(
          title: _t('تذكير هادئ قبل الأذان', 'Quiet reminder before the adhan'),
          values: const [0, 5, 10, 15, 30],
          selected: settings.preReminderMinutes,
          label: (minutes) => minutes == 0
              ? _t('بدون', 'None')
              : _t('$minutes ${minutes <= 10 ? 'دقائق' : 'دقيقة'}',
                  '$minutes min'),
          onSelected: (minutes) async {
            await settings.setPreReminder(minutes);
            await prayerService.alertsChanged();
          },
        ),
      ],
    ]);
  }

  Widget _readiness(AdhanStatus status) {
    Widget row(bool ok, String title, String help, AlertSettingsPage page,
            {bool optional = false}) =>
        ListTile(
          leading: Icon(
              ok
                  ? AppIcons.selected
                  : optional
                      ? Icons.info_outline_rounded
                      : Icons.error_rounded,
              color: ok
                  ? Theme.of(context).colorScheme.primary
                  : optional
                      ? ColorResource.secondary
                      : ColorResource.error),
          title: Text(title),
          subtitle: ok ? null : Text(help),
          trailing: ok
              ? null
              : TextButton(
                  onPressed: () => AdhanNotifications.openSettings(page),
                  child: Text(_t('إصلاح', 'Fix'))),
        );
    return SettingsCard(
      title: status.ready
          ? _t('هاتفك جاهز للأذان', 'Your phone is ready for the adhan')
          : _t('الأذان يحتاج انتباهك', 'The adhan needs your attention'),
      children: [
        row(
            status.notifications,
            _t('الإشعارات مسموحة', 'Notifications allowed'),
            _t('متوقفة الآن، ولن يصلك الأذان.',
                'They are off, so the adhan cannot reach you.'),
            AlertSettingsPage.notifications),
        row(
            status.exactAlarms,
            _t('المنبّه في وقته بالضبط', 'Alarms ring on time'),
            _t('بدونه قد يتأخر الأذان.', 'Without this the adhan may be late.'),
            AlertSettingsPage.exactAlarms),
        row(
            status.alarmVolume > 0,
            _t('صوت المنبّه مسموع', 'Alarm volume is on'),
            _t('صوت المنبّه في هاتفك صفر.', 'Your alarm volume is zero.'),
            AlertSettingsPage.alarmVolume),
        row(
            status.batteryUnrestricted,
            _t('البطارية غير مقيّدة', 'Battery is unrestricted'),
            _t('مستحسن لهواتف سامسونج وشاومي وهواوي حتى لا يوقف النظام التطبيق.',
                'Recommended on Samsung, Xiaomi and Huawei, which may stop apps.'),
            AlertSettingsPage.battery,
            optional: true),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: SizedBox(
            width: double.infinity,
            child: status.playing
                ? FilledButton.icon(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48)),
                    onPressed: () async {
                      await AdhanNotifications.stop();
                      await _refresh();
                    },
                    icon: const Icon(Icons.stop_rounded),
                    label: Text(_t('إيقاف الأذان', 'Stop adhan')))
                : OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48)),
                    onPressed: _testIn > 0 ? null : _test,
                    icon: const Icon(Icons.alarm_rounded),
                    label: Text(_testIn > 0
                        ? _t('يرن بعد $_testIn ثانية، أغلق الشاشة إن أردت',
                            'Rings in $_testIn s, lock the phone if you like')
                        : _t('جرّب الأذان بعد 15 ثانية',
                            'Test the adhan in 15 seconds')),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _voice(PrayerAlertSettings settings) {
    final status = _status;
    // iPhone alerts are limited to short sounds, so there is nothing to pick.
    if (status == null) return const SizedBox.shrink();
    return SettingsCard(title: _t('صوت الأذان', 'Adhan voice'), children: [
      RadioGroup<AdhanVoice>(
        groupValue: settings.voice,
        onChanged: (voice) async {
          if (voice == null) return;
          await settings.setVoice(voice);
          await prayerService.alertsChanged();
        },
        child: Column(children: [
          if (status.hasQatami)
            RadioListTile<AdhanVoice>(
              value: AdhanVoice.qatami,
              title: Text(_t('ناصر القطامي', 'Nasser Al-Qatami')),
              subtitle: Text(_t('الأذان كاملًا', 'The full adhan')),
              secondary: _playButton(AdhanVoice.qatami),
            ),
          RadioListTile<AdhanVoice>(
            value: AdhanVoice.short,
            title: Text(_t('أذان قصير', 'Short adhan')),
            subtitle: Text(_t('نحو نصف دقيقة', 'About half a minute')),
            secondary: _playButton(AdhanVoice.short),
          ),
        ]),
      ),
      SwitchListTile.adaptive(
        title: Text(_t('يرن في الوضع الصامت', 'Ring in silent mode')),
        subtitle: Text(settings.ringInSilentMode
            ? _t('يعمل على صوت المنبّه مثل الساعة المنبّهة',
                'Uses the alarm volume, like an alarm clock')
            : _t('في الوضع الصامت يصلك إشعار فقط',
                'In silent mode you only get a notification')),
        value: settings.ringInSilentMode,
        onChanged: (value) async {
          await settings.setRingInSilentMode(value);
          await prayerService.alertsChanged();
        },
      ),
    ]);
  }

  Widget _playButton(AdhanVoice voice) {
    final playing = _status?.playing ?? false;
    return IconButton(
      tooltip: playing ? _t('إيقاف', 'Stop') : _t('استماع', 'Listen'),
      onPressed: () => _togglePreview(voice),
      color: Theme.of(context).colorScheme.primary,
      icon: Icon(playing
          ? Icons.stop_circle_outlined
          : Icons.play_circle_outline_rounded),
    );
  }

  Widget _quietReminders(PrayerAlertSettings settings) =>
      SettingsCard(title: _t('تذكيرات الأذكار', 'Azkar reminders'), children: [
        _switch(
            _t('أذكار الصباح', 'Morning azkar'),
            _t('بعد الفجر بنصف ساعة', 'Half an hour after Fajr'),
            settings.morningAzkar,
            settings.setMorningAzkar),
        _switch(
            _t('أذكار المساء', 'Evening azkar'),
            _t('بعد العصر بنصف ساعة', 'Half an hour after Asr'),
            settings.eveningAzkar,
            settings.setEveningAzkar),
        _switch(_t('أذكار النوم', 'Sleep azkar'), clockText(22, 30),
            settings.sleepAzkar, settings.setSleepAzkar),
        _switch(
            _t('سورة الكهف يوم الجمعة', 'Al-Kahf on Fridays'),
            _t('الجمعة الساعة ${clockText(10, 0)}',
                'Fridays at ${clockText(10, 0)}'),
            settings.fridayKahf,
            settings.setFridayKahf),
      ]);

  Widget _nightPrayers(PrayerAlertSettings settings) => SettingsCard(
          title: _t('الصيام والنوافل', 'Fasting and voluntary prayers'),
          children: [
            _switch(
                _t('صيام التطوع', 'Voluntary fasting'),
                _t('مساء ما قبل الاثنين والخميس والأيام البيض وعرفة وعاشوراء',
                    'The evening before Mondays, Thursdays, white days, Arafah and Ashura'),
                settings.fasting,
                settings.setFasting),
            _switch(
                _t('سحور رمضان', 'Ramadan suhoor'),
                _t('قبل الفجر بـ45 دقيقة في رمضان',
                    '45 minutes before Fajr in Ramadan'),
                settings.suhoor,
                settings.setSuhoor),
            _switch(
                _t('صلاة الضحى', 'Duha'),
                _t('تذكير بعد الشروق بـ25 دقيقة', '25 minutes after sunrise'),
                settings.duha,
                settings.setDuha),
            _switch(
                _t('قيام الليل', 'Night prayer'),
                _t('تذكير هادئ في الوقت الذي تختاره',
                    'A quiet reminder you time'),
                settings.qiyam,
                settings.setQiyam),
            if (settings.qiyam)
              ListTile(
                title: Text(_t('موعد قيام الليل', 'Night prayer time')),
                trailing:
                    Text(clockText(settings.qiyamHour, settings.qiyamMinute)),
                onTap: () async {
                  final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                          hour: settings.qiyamHour,
                          minute: settings.qiyamMinute));
                  if (time == null) return;
                  await settings.setQiyamTime(time.hour, time.minute);
                  await prayerService.alertsChanged();
                },
              ),
            _switch(
                _t('الأذان الأول للفجر', 'First Fajr adhan'),
                _t('أذان قبل دخول وقت الفجر', 'An adhan before Fajr begins'),
                settings.firstFajr,
                settings.setFirstFajr),
            if (settings.firstFajr)
              ChoiceRow<int>(
                title: _t('قبل الفجر بـ', 'Before Fajr'),
                values: const [30, 45, 60, 90],
                selected: settings.firstFajrLeadMinutes,
                label: (minutes) => _t('$minutes دقيقة', '$minutes min'),
                onSelected: (minutes) async {
                  await settings.setFirstFajrLead(minutes);
                  await prayerService.alertsChanged();
                },
              ),
          ]);
}
