import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import 'package:islamy/core/bottom_navigation_bar/presentation/controllers/bottom_nav_controller.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/hijri/hijri_day.dart';
import 'package:islamy/core/prayer/adhan_plan.dart';
import 'package:islamy/core/prayer/prayer_alert_settings.dart';
import 'package:islamy/core/prayer/prayer_log.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/color_resource.dart';
import 'package:islamy/core/widgets/app_disclosure_indicator.dart';
import 'package:islamy/core/widgets/readable_content.dart';
import 'package:islamy/features/azkar/data/dhikr_strip.dart';
import 'package:islamy/features/azkar/presentation/pages/azkar_page.dart';
import 'package:islamy/features/calendar/hijri_calendar_page.dart';
import 'package:islamy/features/khatma/khatma_page.dart';
import 'package:islamy/features/khatma/khatma_plan.dart';
import 'package:islamy/features/prayer/presentation/pages/adhan_settings_page.dart';
import 'package:islamy/features/qiblahCompass/presentation/pages/q_new.dart';
import 'package:islamy/features/quran/presentation/pages/quran_page.dart';

import '../controllers/home_controller.dart';
import '../widgets/day_arc.dart';

/// Surat Al-Kahf opens on this page of the Madinah mushaf.
const kahfPage = 293;

class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    return Scaffold(
      body: SafeArea(
        child: ReadableContent(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
            children: [
              _header(context, ar),
              const SizedBox(height: 18),
              AnimatedBuilder(
                animation: Listenable.merge(
                    [prayerService, prayerAlertSettings, prayerLog]),
                builder: (context, _) {
                  final schedule = prayerService.schedule;
                  if (schedule == null) return _setCity(context, ar);
                  return Column(children: [
                    DayArc(
                        schedule: schedule,
                        arabic: ar,
                        onTap: () =>
                            Get.find<BottomNavController>().onItemTapped(2)),
                    if (!prayerAlertSettings.dailyAdhan) ...[
                      const SizedBox(height: 10),
                      _Tile(
                        icon: AppIcons.notifications,
                        gold: true,
                        title: ar ? 'الأذان متوقف' : 'The adhan is off',
                        subtitle: ar
                            ? 'فعّله ليرن في وقت كل صلاة'
                            : 'Turn it on to hear it at each prayer',
                        onTap: () => Get.to(() => const AdhanSettingsPage()),
                      ),
                    ],
                    const SizedBox(height: 14),
                    _PrayerLogCard(schedule: schedule, arabic: ar),
                  ]);
                },
              ),
              const SizedBox(height: 14),
              AnimatedBuilder(
                animation: Listenable.merge([prayerService, hijriSettings]),
                builder: (context, _) => _ramadan(ar),
              ),
              _forNow(context, ar),
              AnimatedBuilder(
                animation: khatmaPlan,
                builder: (context, _) => _khatma(ar),
              ),
              const SizedBox(height: 14),
              _DhikrCard(arabic: ar),
              const SizedBox(height: 26),
              Text(ar ? 'استكشف' : 'Explore',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              _explore(context, ar),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, bool ar) => Row(children: [
        Image.asset('assets/images/logoApp.png', width: 42, height: 42),
        const SizedBox(width: 10),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => Get.to(() => const HijriCalendarPage()),
            child: Obx(() => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(controller.greetingFor(ar),
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text(controller.hijriDateFor(ar),
                        style: Theme.of(context).textTheme.bodyMedium),
                  ],
                )),
          ),
        ),
        IconButton(
            tooltip: ar ? 'اتجاه القبلة' : 'Qiblah',
            onPressed: () => Get.to(() => const QiblaScreen()),
            color: Theme.of(context).colorScheme.primary,
            icon: Icon(AppIcons.qiblah)),
      ]);

  Widget _setCity(BuildContext context, bool ar) => Material(
        color: ColorResource.primary,
        borderRadius: BorderRadius.circular(28),
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: () => Get.find<BottomNavController>().onItemTapped(2),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ar ? 'مواقيت الصلاة' : 'Prayer times',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                    ar
                        ? 'حدد مدينتك لعرض وقت الصلاة القادمة.'
                        : 'Set your city to see the next prayer.',
                    style: const TextStyle(color: Color(0xFFD7E9DE))),
                const SizedBox(height: 18),
                Row(children: [
                  Flexible(
                      child: Text(ar ? 'اختيار المدينة' : 'Choose city',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700))),
                  const SizedBox(width: 4),
                  const AppDisclosureIndicator(color: Colors.white),
                ]),
              ],
            ),
          ),
        ),
      );

  /// Counts down to Ramadan, then carries each day's suhoor and iftar.
  Widget _ramadan(bool ar) {
    final now = controller.now();
    final today = HijriDay.of(now);
    final String title, subtitle;
    if (today.isRamadan) {
      title = ar ? 'رمضان، اليوم ${today.day}' : 'Ramadan, day ${today.day}';
      final schedule = prayerService.schedule;
      String at(PrayerSlot slot) => schedule!.format(
          schedule.entries.firstWhere((entry) => entry.en == slot.en).time);
      subtitle = schedule == null
          ? (ar ? 'تقبّل الله صيامك' : 'May your fast be accepted')
          : ar
              ? 'الإمساك ${at(PrayerSlot.fajr)}، الإفطار ${at(PrayerSlot.maghrib)}'
              : 'Fast from ${at(PrayerSlot.fajr)} until ${at(PrayerSlot.maghrib)}';
    } else {
      final start = HijriOccasion.ramadan.nextFrom(now);
      final days = daysBetween(now, start);
      if (days > 45) return const SizedBox.shrink();
      title = ar
          ? 'رمضان ${inDaysText(days, true)}'
          : 'Ramadan ${inDaysText(days, false).toLowerCase()}';
      subtitle = ar
          ? 'استعد له بختمة وصيام تطوع'
          : 'Prepare with a khatma and voluntary fasts';
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _Tile(
        icon: AppIcons.moon,
        gold: true,
        title: title,
        subtitle: subtitle,
        onTap: () => Get.to(() => const HijriCalendarPage()),
      ),
    );
  }

  /// What fits this hour: Al-Kahf on Friday, then the azkar of the moment.
  Widget _forNow(BuildContext context, bool ar) {
    final now = controller.now();
    final night = now.hour >= 21 || now.hour < 4;
    final (category, title, subtitle, icon) = night
        ? (
            'sleep',
            ar ? 'أذكار النوم' : 'Sleep azkar',
            ar ? 'اختم يومك بذكر الله' : 'End your day with remembrance',
            AppIcons.bed
          )
        : now.hour < 12
            ? (
                'azkar-sabah',
                ar ? 'أذكار الصباح' : 'Morning azkar',
                ar ? 'وقتها الآن' : 'It is their time now',
                AppIcons.sun
              )
            : now.hour >= 15
                ? (
                    'azkar-masaa',
                    ar ? 'أذكار المساء' : 'Evening azkar',
                    ar ? 'وقتها الآن' : 'It is their time now',
                    AppIcons.moon
                  )
                : (
                    'after_prayer',
                    ar ? 'أذكار بعد الصلاة' : 'After prayer',
                    ar ? 'دقيقة بعد كل صلاة' : 'A minute after each prayer',
                    AppIcons.azkar
                  );
    return Column(children: [
      if (now.weekday == DateTime.friday) ...[
        _Tile(
          icon: AppIcons.quran,
          gold: true,
          title: ar ? 'سورة الكهف' : 'Surat Al-Kahf',
          subtitle: ar ? 'نور ما بين الجمعتين' : 'For your Friday',
          onTap: () => Get.to(() => const MushafReader(initialPage: kahfPage)),
        ),
        const SizedBox(height: 10),
      ],
      _Tile(
        icon: icon,
        title: title,
        subtitle: subtitle,
        onTap: () => openAzkar(context, category),
      ),
      const SizedBox(height: 10),
    ]);
  }

  Widget _khatma(bool ar) {
    final plan = khatmaPlan;
    if (!plan.active || plan.finished) {
      return _Tile(
        icon: AppIcons.quran,
        title: ar ? 'ابدأ ختمة' : 'Start a khatma',
        subtitle:
            ar ? 'ورد يومي يناسب وقتك' : 'A daily portion that fits your time',
        onTap: () => Get.to(() => const KhatmaPage()),
      );
    }
    return _Tile(
      icon: AppIcons.quran,
      title: plan.doneToday
          ? (ar ? 'اكتمل ورد اليوم' : "Today's portion is done")
          : (ar
              ? 'ورد اليوم: ${pagesText(plan.pagesLeftToday, true)}'
              : 'Today: ${pagesText(plan.pagesLeftToday, false)}'),
      subtitle: ar
          ? 'اليوم ${plan.dayNumber} من ${plan.days}، تابع من صفحة ${plan.nextPage}'
          : 'Day ${plan.dayNumber} of ${plan.days}, continue from page ${plan.nextPage}',
      progress: plan.progress,
      onTap: () => Get.to(() => const KhatmaPage()),
    );
  }

  Widget _explore(BuildContext context, bool ar) {
    final items = <(String, IconData, VoidCallback)>[
      (
        ar ? 'المصحف' : 'Mushaf',
        AppIcons.quran,
        () => Get.find<BottomNavController>().onItemTapped(1)
      ),
      (
        ar ? 'الأذكار' : 'Azkar',
        AppIcons.azkar,
        () => Get.toNamed('/azkar_screen')
      ),
      (
        ar ? 'التسبيح' : 'Tasbeeh',
        AppIcons.tasbeeh,
        () => Get.toNamed('/tasbeeh_screen')
      ),
      (
        ar ? 'القبلة' : 'Qiblah',
        AppIcons.qiblah,
        () => Get.to(() => const QiblaScreen())
      ),
      (
        ar ? 'الختمة' : 'Khatma',
        AppIcons.bookmark,
        () => Get.to(() => const KhatmaPage())
      ),
      (
        DhikrStrip.supported
            ? (ar ? 'شريط الذكر' : 'Dhikr strip')
            : (ar ? 'أذكاري' : 'My dhikr'),
        AppIcons.notifications,
        () => Get.toNamed('/personal_reminders')
      ),
    ];
    return LayoutBuilder(builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final columns = scale > 1.6
          ? 1
          : scale > 1.2 || constraints.maxWidth < 300
              ? 2
              : 3;
      const gap = 10.0;
      final width =
          (constraints.maxWidth - gap * (columns - 1)) / columns - .01;
      final colors = Theme.of(context).colorScheme;
      return Wrap(spacing: gap, runSpacing: gap, children: [
        for (final (label, icon, onTap) in items)
          SizedBox(
            width: width,
            child: Material(
              color: colors.surface,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onTap,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
                  child: Column(children: [
                    Icon(icon, color: colors.primary, size: 26),
                    const SizedBox(height: 8),
                    Text(label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
          ),
      ]);
    });
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.gold = false,
    this.progress,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final bool gold;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = gold ? ColorResource.secondary : colors.primary;
    final progress = this.progress;
    return Material(
      color: gold
          ? Color.alphaBlend(
              ColorResource.secondary.withValues(alpha: .14), colors.surface)
          : colors.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(children: [
              Icon(icon, color: accent, size: 26),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontSize: 14)),
                  ],
                ),
              ),
              const AppDisclosureIndicator(),
            ]),
          ),
          if (progress != null)
            LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                backgroundColor: accent.withValues(alpha: .12)),
        ]),
      ),
    );
  }
}

/// Five marks for today's prayers; a prayer can be marked once its time is in.
class _PrayerLogCard extends StatelessWidget {
  const _PrayerLogCard({required this.schedule, required this.arabic});
  final PrayerSchedule schedule;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = schedule.localDate(now);
    final streak = prayerLog.streak(today);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
      decoration: BoxDecoration(
          color: colors.surface, borderRadius: BorderRadius.circular(18)),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(children: [
            Expanded(
              child: Text(arabic ? 'صلواتي اليوم' : 'My prayers today',
                  style:
                      text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
            if (streak > 0)
              Flexible(
                child: Text(
                    arabic
                        ? 'أيام كاملة متتالية: $streak'
                        : 'Full days in a row: $streak',
                    textAlign: TextAlign.end,
                    style: text.bodySmall?.copyWith(
                        color: ColorResource.secondary,
                        fontWeight: FontWeight.w700)),
              ),
          ]),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final slot in PrayerSlot.values)
              Expanded(
                child: _mark(
                    context,
                    slot,
                    prayerLog.isPrayed(today, slot),
                    !schedule.entries
                        .firstWhere((entry) => entry.en == slot.en)
                        .time
                        .isAfter(now),
                    today),
              ),
          ],
        ),
      ]),
    );
  }

  Widget _mark(BuildContext context, PrayerSlot slot, bool prayed, bool entered,
      DateTime today) {
    final colors = Theme.of(context).colorScheme;
    final name = arabic ? slot.ar : slot.en;
    final onTap = entered
        ? () {
            HapticFeedback.selectionClick();
            prayerLog.toggle(today, slot);
            ProductAnalytics.instance.track(ProductEvent.prayerLogged);
          }
        : null;
    return Semantics(
      button: true,
      enabled: entered,
      checked: prayed,
      label: arabic ? 'صليت $name' : 'Prayed $name',
      onTap: onTap,
      child: ExcludeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: prayed ? colors.primary : Colors.transparent,
                  border: Border.all(
                      width: 2,
                      color: prayed || entered
                          ? colors.primary
                          : Theme.of(context).dividerColor),
                ),
                child: prayed
                    ? Icon(Icons.check_rounded,
                        size: 22, color: colors.onPrimary)
                    : null,
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(name,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: entered
                            ? colors.onSurface
                            : colors.onSurfaceVariant)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// One dhikr at a time; tapping it brings the next.
class _DhikrCard extends StatefulWidget {
  const _DhikrCard({required this.arabic});
  final bool arabic;
  @override
  State<_DhikrCard> createState() => _DhikrCardState();
}

class _DhikrCardState extends State<_DhikrCard> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = shortAdhkar[_index];
    return Semantics(
      button: true,
      hint: widget.arabic ? 'اضغط لذكر آخر' : 'Tap for another dhikr',
      child: Material(
        color: dark ? const Color(0xFF2B2A20) : ColorResource.accent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _index = (_index + 1) % shortAdhkar.length);
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
            child: Column(children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: SizedBox(
                  key: ValueKey(_index),
                  width: double.infinity,
                  child: Text(text,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 25,
                          height: 1.7,
                          color: dark
                              ? ColorResource.accent
                              : const Color(0xFF123F33))),
                ),
              ),
              const SizedBox(height: 6),
              ExcludeSemantics(
                child: Text(
                    widget.arabic ? 'اضغط لذكر آخر' : 'Tap for another dhikr',
                    style: TextStyle(
                        fontSize: 13,
                        color: dark
                            ? const Color(0xFFCFC6AE)
                            : const Color(0xFF5E5538))),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
