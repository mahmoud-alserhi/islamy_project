import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import 'package:islamy/core/prayer/prayer_alert_settings.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/color_resource.dart';
import 'package:islamy/core/widgets/readable_content.dart';
import 'package:islamy/core/widgets/settings_card.dart';
import 'package:islamy/features/prayer/presentation/pages/adhan_settings_page.dart'
    show changeAlert;
import 'package:islamy/features/quran/presentation/pages/quran_page.dart';

import 'khatma_plan.dart';

/// Opens the mushaf at the next unread page of the plan.
Future<void> continueKhatma() async =>
    Get.to<void>(() => MushafReader(initialPage: khatmaPlan.nextPage));

String pagesText(int pages, bool ar) {
  if (!ar) return pages == 1 ? '1 page' : '$pages pages';
  return switch (pages) {
    1 => 'صفحة واحدة',
    2 => 'صفحتان',
    >= 3 && <= 10 => '$pages صفحات',
    _ => '$pages صفحة',
  };
}

class KhatmaPage extends StatefulWidget {
  const KhatmaPage({super.key});
  @override
  State<KhatmaPage> createState() => _KhatmaPageState();
}

class _KhatmaPageState extends State<KhatmaPage> {
  int _days = 30;

  bool get _ar => Get.locale?.languageCode == 'ar';
  String _t(String ar, String en) => _ar ? ar : en;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(_t('الختمة', 'Khatma'))),
        body: AnimatedBuilder(
          animation: Listenable.merge([khatmaPlan, prayerAlertSettings]),
          builder: (context, _) => ReadableContent(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
              children: !khatmaPlan.active
                  ? _choose(context)
                  : khatmaPlan.finished
                      ? _finished(context)
                      : _progress(context),
            ),
          ),
        ),
      );

  List<Widget> _choose(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final perDay = (mushafPages / _days).ceil();
    return [
      Text(_t('في كم يومًا تختم؟', 'How many days for your khatma?'),
          style: text.headlineLarge),
      const SizedBox(height: 8),
      Text(
          _t('نقسم المصحف على أيامك، ونحفظ تقدمك وأنت تقلب الصفحات.',
              'The mushaf is divided over your days, and turning pages saves your progress.'),
          style: text.bodyMedium),
      const SizedBox(height: 20),
      SettingsCard(children: [
        ChoiceRow<int>(
          title: _t('المدة', 'Duration'),
          values: KhatmaPlan.durations,
          selected: _days,
          label: (days) =>
              _t(days <= 10 ? '$days أيام' : '$days يومًا', '$days days'),
          onSelected: (days) => setState(() => _days = days),
        ),
        ListTile(
          title: Text(_t('وردك اليومي', 'Your daily portion')),
          trailing: Text(pagesText(perDay, _ar),
              style: text.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.primary)),
        ),
      ]),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: () async {
          await khatmaPlan.start(_days);
          ProductAnalytics.instance.track(ProductEvent.khatmaStarted);
        },
        child: Text(_t('ابدأ الختمة', 'Start khatma')),
      ),
      if (khatmaPlan.completed > 0) _completedCount(context),
    ];
  }

  List<Widget> _progress(BuildContext context) {
    final plan = khatmaPlan;
    final text = Theme.of(context).textTheme;
    final accent = Theme.of(context).colorScheme.primary;
    return [
      Center(
        child: SizedBox.square(
          dimension: 190,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: plan.progress,
                strokeWidth: 12,
                strokeCap: StrokeCap.round,
                backgroundColor: accent.withValues(alpha: .12),
                semanticsLabel: _t('تقدم الختمة', 'Khatma progress'),
              ),
            ),
            FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(26),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${(plan.progress * 100).floor()}%',
                      style: text.displayLarge),
                  Text(
                      _t('${plan.pagesRead} من $mushafPages',
                          '${plan.pagesRead} / $mushafPages'),
                      style: text.bodyMedium),
                ]),
              ),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 26),
      SettingsCard(
        title: plan.doneToday
            ? _t('اكتمل ورد اليوم', "Today's portion is done")
            : _t('ورد اليوم', "Today's portion"),
        children: [
          ListTile(
            title: Text(plan.doneToday
                ? _t('تقبّل الله منك', 'May Allah accept it')
                : _t('من صفحة ${plan.nextPage} إلى ${plan.todayTarget}',
                    'Pages ${plan.nextPage} to ${plan.todayTarget}')),
            subtitle: Text(plan.doneToday
                ? _t('يمكنك المتابعة من صفحة ${plan.nextPage}',
                    'You can continue from page ${plan.nextPage}')
                : _t('بقي ${pagesText(plan.pagesLeftToday, true)}',
                    '${pagesText(plan.pagesLeftToday, false)} left')),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(children: [
              FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50)),
                onPressed: continueKhatma,
                child: Text(_t('تابع القراءة', 'Continue reading')),
              ),
              if (!plan.doneToday)
                TextButton(
                  style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48)),
                  onPressed: () async {
                    await plan.finishToday();
                    ProductAnalytics.instance
                        .track(ProductEvent.khatmaPortionDone);
                  },
                  child:
                      Text(_t('أتممت ورد اليوم', "I finished today's portion")),
                ),
            ]),
          ),
        ],
      ),
      SettingsCard(title: _t('الخطة', 'Plan'), children: [
        ListTile(
          title: Text(_t('اليوم ${plan.dayNumber} من ${plan.days}',
              'Day ${plan.dayNumber} of ${plan.days}')),
          subtitle: Text(plan.dayNumber > plan.days
              ? _t('انتهت المدة، أكمل ما بقي على مهلك.',
                  'The time is up, finish the rest at your pace.')
              : _t('ما يفوتك يُضاف إلى ورد اليوم التالي.',
                  'What you miss is added to the next day.')),
        ),
        SwitchListTile.adaptive(
          title: Text(_t('تذكير الورد', 'Daily reminder')),
          subtitle: Text(_time(prayerAlertSettings)),
          value: prayerAlertSettings.khatmaReminder,
          onChanged: (value) => changeAlert(
              context, value, prayerAlertSettings.setKhatmaReminder),
        ),
        if (prayerAlertSettings.khatmaReminder)
          ListTile(
            title: Text(_t('وقت التذكير', 'Reminder time')),
            trailing: Text(_time(prayerAlertSettings)),
            onTap: () async {
              final time = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(
                      hour: prayerAlertSettings.khatmaHour,
                      minute: prayerAlertSettings.khatmaMinute));
              if (time == null) return;
              await prayerAlertSettings.setKhatmaTime(time.hour, time.minute);
              await prayerService.alertsChanged();
            },
          ),
      ]),
      TextButton(
        style: TextButton.styleFrom(
            minimumSize: const Size(44, 48),
            foregroundColor: Theme.of(context).colorScheme.error),
        onPressed: () => _confirmStop(context),
        child: Text(_t('إنهاء هذه الختمة', 'End this khatma')),
      ),
      if (plan.completed > 0) _completedCount(context),
    ];
  }

  List<Widget> _finished(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return [
      const SizedBox(height: 36),
      const Icon(Icons.auto_awesome_rounded,
          size: 60, color: ColorResource.secondary),
      const SizedBox(height: 20),
      Text(_t('أتممت ختمتك', 'You finished your khatma'),
          textAlign: TextAlign.center, style: text.headlineLarge),
      const SizedBox(height: 8),
      Text(
          _t('تقبّل الله منك، وجعل القرآن ربيع قلبك.',
              'May Allah accept it from you.'),
          textAlign: TextAlign.center,
          style: text.bodyMedium),
      const SizedBox(height: 28),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: khatmaPlan.stop,
        child: Text(_t('ابدأ ختمة جديدة', 'Start a new khatma')),
      ),
      _completedCount(context),
    ];
  }

  Widget _completedCount(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18),
        child: Text(
            _t('الختمات المكتملة: ${khatmaPlan.completed}',
                'Completed: ${khatmaPlan.completed}'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium),
      );

  String _time(PrayerAlertSettings settings) =>
      '${settings.khatmaHour.toString().padLeft(2, '0')}:${settings.khatmaMinute.toString().padLeft(2, '0')}';

  Future<void> _confirmStop(BuildContext context) async {
    final confirmed = await showAdaptiveDialog<bool>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: Text(_t('إنهاء الختمة؟', 'End this khatma?')),
        content: Text(_t('سيُحذف تقدمك في هذه الختمة.',
            'Your progress in this khatma will be deleted.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(_t('متابعة الختمة', 'Keep it'))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(_t('إنهاء', 'End'))),
        ],
      ),
    );
    if (confirmed ?? false) await khatmaPlan.stop();
  }
}
