import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/prayer/city_picker.dart';
import 'package:islamy/core/prayer/prayer_alert_settings.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/routes/app_pages.dart';
import 'package:islamy/core/themes/color_resource.dart';
import 'package:islamy/core/widgets/readable_content.dart';
import 'package:islamy/features/azkar/data/dhikr_strip.dart';
import 'package:islamy/features/prayer/presentation/pages/adhan_settings_page.dart'
    show changeAlert;
import 'package:shared_preferences/shared_preferences.dart';

/// Shown once: the few choices without which the app stays silent.
class SetupPage extends StatefulWidget {
  const SetupPage({super.key});

  static const _doneKey = 'setup_done_v1';
  static Future<bool> isDone() async =>
      (await SharedPreferences.getInstance()).getBool(_doneKey) ?? false;

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> with WidgetsBindingObserver {
  bool _locating = false;

  bool get _ar => Get.locale?.languageCode == 'ar';
  String _t(String ar, String en) => _ar ? ar : en;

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
    if (state == AppLifecycleState.resumed) dhikrStrip.sync();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    await prayerService.chooseCity(null);
    final issue = prayerService.locationIssue;
    if (issue == PrayerLocationIssue.servicesDisabled) {
      await Geolocator.openLocationSettings();
    } else if (issue == PrayerLocationIssue.permissionPermanentlyDenied) {
      await Geolocator.openAppSettings();
    }
    if (mounted) setState(() => _locating = false);
  }

  Future<void> _finish() async {
    await (await SharedPreferences.getInstance())
        .setBool(SetupPage._doneKey, true);
    ProductAnalytics.instance.track(ProductEvent.setupFinished);
    await Get.offAllNamed<void>(Routes.homeScreen);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ReadableContent(
            maxWidth: 520,
            child: AnimatedBuilder(
              animation: Listenable.merge(
                  [prayerService, prayerAlertSettings, dhikrStrip]),
              builder: (context, _) => Column(children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 28, 22, 16),
                    children: _content(context),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54)),
                    onPressed: _finish,
                    child: Text(_t('ابدأ', 'Start'),
                        style: const TextStyle(fontSize: 17)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );

  List<Widget> _content(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final schedule = prayerService.schedule;
    final azkar =
        prayerAlertSettings.morningAzkar && prayerAlertSettings.eveningAzkar;
    return [
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: Image.asset('assets/images/logoApp.png', width: 64, height: 64),
      ),
      const SizedBox(height: 18),
      Text(_t('جهّز إسلامي ليومك', 'Set up Islamy for your day'),
          style: text.headlineLarge),
      const SizedBox(height: 6),
      Text(
          _t('يمكنك تغيير كل هذا لاحقًا من الإعدادات.',
              'You can change all of this later.'),
          style: text.bodyMedium),
      const SizedBox(height: 24),
      _step(
        done: schedule != null,
        icon: AppIcons.location,
        title: schedule == null
            ? _t('موقعك', 'Your location')
            : (_ar ? schedule.locationAr : schedule.locationEn),
        body: schedule == null
            ? _t('لحساب مواقيت الصلاة واتجاه القبلة. يبقى على هاتفك.',
                'For prayer times and the Qiblah. It stays on your phone.')
            : _t('${schedule.next.ar} ${schedule.format(schedule.next.time)}',
                '${schedule.next.en} ${schedule.format(schedule.next.time)}'),
        actions: [
          if (schedule == null)
            _action(
                _locating
                    ? _t('نحدد موقعك…', 'Locating…')
                    : _t('استخدم موقعي', 'Use my location'),
                _locating ? null : _locate),
          TextButton(
              style: TextButton.styleFrom(
                  minimumSize: const Size(44, 46),
                  padding: schedule == null
                      ? null
                      : const EdgeInsetsDirectional.only(end: 12)),
              onPressed: () => showCityPicker(context),
              child: Text(schedule == null
                  ? _t('اختيار مدينة', 'Choose a city')
                  : _t('تغيير', 'Change'))),
        ],
      ),
      _step(
        done: prayerAlertSettings.dailyAdhan,
        icon: AppIcons.notifications,
        title: _t('الأذان', 'Adhan'),
        body: _t('يرن في وقت كل صلاة، حتى والتطبيق مغلق.',
            'Rings at each prayer, even with the app closed.'),
        actions: [
          if (!prayerAlertSettings.dailyAdhan)
            _action(
                _t('تفعيل الأذان', 'Turn on the adhan'),
                () => changeAlert(
                    context, true, prayerAlertSettings.setDailyAdhan)),
        ],
      ),
      if (DhikrStrip.supported)
        _step(
          done: dhikrStrip.active,
          icon: Icons.auto_awesome_outlined,
          title: _t('شريط الذكر', 'Dhikr strip'),
          body: dhikrStrip.enabled && !dhikrStrip.permissionGranted
              ? _t('اختر «إسلامي» من القائمة التي تُفتح، ثم فعّل السماح.',
                  'Pick Islamy in the list that opens, then allow it.')
              : _t(
                  'ذكر مختلف كلما فتحت هاتفك، ثم كل خمس دقائق، ويختفي بعد 15 ثانية.',
                  'A different dhikr at each unlock and every five minutes, gone after 15 seconds.'),
          actions: [
            if (!dhikrStrip.active)
              _action(_t('تفعيل الشريط', 'Turn on the strip'),
                  () => dhikrStrip.setEnabled(true)),
          ],
        ),
      _step(
        done: azkar,
        icon: AppIcons.sun,
        title: _t('أذكار الصباح والمساء', 'Morning and evening azkar'),
        body: _t('تذكير هادئ بعد الفجر وبعد العصر.',
            'A quiet reminder after Fajr and after Asr.'),
        actions: [
          if (!azkar)
            _action(
                _t('ذكّرني', 'Remind me'),
                () => changeAlert(context, true, (value) async {
                      await prayerAlertSettings.setMorningAzkar(value);
                      await prayerAlertSettings.setEveningAzkar(value);
                    })),
        ],
      ),
    ];
  }

  Widget _action(String label, VoidCallback? onPressed) => FilledButton.tonal(
      style: FilledButton.styleFrom(minimumSize: const Size(44, 46)),
      onPressed: onPressed,
      child: Text(label));

  Widget _step({
    required bool done,
    required IconData icon,
    required String title,
    required String body,
    required List<Widget> actions,
  }) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
          color: colors.surface, borderRadius: BorderRadius.circular(20)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(done ? AppIcons.selected : icon,
            semanticLabel: done ? _t('جاهز', 'Ready') : null,
            color: done ? colors.primary : ColorResource.secondary,
            size: 28),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style:
                      text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(body, style: text.bodyMedium?.copyWith(fontSize: 15)),
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 4, children: actions),
              ],
            ],
          ),
        ),
      ]),
    );
  }
}
