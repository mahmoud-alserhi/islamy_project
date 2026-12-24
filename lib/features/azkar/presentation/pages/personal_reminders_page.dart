import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import 'package:islamy/core/widgets/readable_content.dart';
import 'package:islamy/core/widgets/settings_card.dart';
import 'package:islamy/features/azkar/data/dhikr_strip.dart';

class PersonalRemindersPage extends StatefulWidget {
  const PersonalRemindersPage({super.key});
  @override
  State<PersonalRemindersPage> createState() => _PersonalRemindersPageState();
}

class _PersonalRemindersPageState extends State<PersonalRemindersPage>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    ProductAnalytics.instance.track(ProductEvent.remindersOpened);
    WidgetsBinding.instance.addObserver(this);
    dhikrStrip.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // The overlay permission is granted in phone settings, outside the app.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) dhikrStrip.sync();
  }

  Future<void> _add() async {
    final controller = TextEditingController();
    final ar = Get.locale?.languageCode == 'ar';
    final text = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
              title: Text(ar ? 'أضف ذكرًا أو دعاءً' : 'Add dhikr or dua'),
              content: TextField(
                  controller: controller,
                  autofocus: true,
                  maxLines: 4,
                  textDirection: TextDirection.rtl,
                  decoration: InputDecoration(
                      hintText: ar ? 'اكتب النص' : 'Enter the text')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(ar ? 'إلغاء' : 'Cancel')),
                FilledButton(
                    onPressed: () =>
                        Navigator.pop(context, controller.text.trim()),
                    child: Text(ar ? 'حفظ' : 'Save'))
              ],
            ));
    controller.dispose();
    if (text == null || text.isEmpty) return;
    await dhikrStrip.add(text);
    ProductAnalytics.instance.track(ProductEvent.reminderAdded);
  }

  Future<bool> _confirmDelete(bool ar) async {
    final title = ar ? 'حذف الذكر؟' : 'Delete dhikr?';
    final message = ar
        ? 'سيُزال هذا الذكر من قائمتك المحفوظة.'
        : 'This dhikr will be removed from your saved list.';
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return await showCupertinoDialog<bool>(
            context: context,
            builder: (dialogContext) => CupertinoAlertDialog(
              title: Text(title),
              content: Text(message),
              actions: [
                CupertinoDialogAction(
                  isDefaultAction: true,
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: Text(ar ? 'إلغاء' : 'Cancel'),
                ),
                CupertinoDialogAction(
                  isDestructiveAction: true,
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: Text(ar ? 'حذف' : 'Delete'),
                ),
              ],
            ),
          ) ??
          false;
    }
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: Text(ar ? 'إلغاء' : 'Cancel')),
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: Text(ar ? 'حذف' : 'Delete')),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(
          title: Text(DhikrStrip.supported
              ? (ar ? 'شريط الذكر' : 'Dhikr strip')
              : (ar ? 'أذكاري' : 'My dhikr'))),
      body: AnimatedBuilder(
        animation: dhikrStrip,
        builder: (context, _) => ReadableContent(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 96),
            children: [
              if (DhikrStrip.supported) _strip(ar),
              SettingsCard(
                title: ar ? 'أذكاري وأدعيتي' : 'My dhikr and duas',
                children: [
                  if (dhikrStrip.own.isEmpty)
                    ListTile(
                      title: Text(ar
                          ? 'أضف ذكرًا أو دعاءً تحبه'
                          : 'Add a dhikr or dua you love'),
                      subtitle: DhikrStrip.supported
                          ? Text(ar
                              ? 'يظهر في الشريط مع بقية الأذكار.'
                              : 'It joins the others in the strip.')
                          : null,
                    ),
                  for (final (index, text) in dhikrStrip.own.indexed)
                    ListTile(
                      title: Text(text,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                              fontFamily: 'Amiri', fontSize: 20)),
                      trailing: IconButton(
                          icon: Icon(AppIcons.delete),
                          tooltip:
                              ar ? 'حذف الذكر المحفوظ' : 'Delete saved dhikr',
                          onPressed: () async {
                            if (!await _confirmDelete(ar)) return;
                            await dhikrStrip.removeAt(index);
                            ProductAnalytics.instance
                                .track(ProductEvent.reminderRemoved);
                          }),
                    ),
                ],
              ),
              SettingsCard(
                title: ar ? 'أذكار التطبيق' : 'Included adhkar',
                children: [
                  for (final text in shortAdhkar)
                    ListTile(
                      title: Text(text,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                              fontFamily: 'Amiri', fontSize: 19, height: 1.6)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: _add,
          icon: Icon(AppIcons.add),
          label: Text(ar ? 'إضافة دعاء' : 'Add dua')),
    );
  }

  Widget _strip(bool ar) {
    final strip = dhikrStrip;
    return SettingsCard(children: [
      SwitchListTile.adaptive(
        title: Text(ar ? 'إظهار شريط الذكر' : 'Show the dhikr strip'),
        subtitle: Text(ar
            ? 'ذكر مختلف عند كل فتح للهاتف، ثم كل ${strip.intervalMinutes} دقائق ما دمت تستخدمه'
            : 'A different dhikr at each unlock, then every ${strip.intervalMinutes} minutes of use'),
        value: strip.enabled,
        onChanged: (value) async {
          await strip.setEnabled(value);
          ProductAnalytics.instance.track(ProductEvent.dhikrStripChanged);
        },
      ),
      if (strip.enabled && !strip.permissionGranted)
        ListTile(
          leading: Icon(Icons.error_rounded,
              color: Theme.of(context).colorScheme.error),
          title: Text(ar
              ? 'اسمح بالظهور فوق التطبيقات'
              : 'Allow display over other apps'),
          subtitle: Text(ar
              ? 'اختر «إسلامي» من القائمة ثم فعّل السماح.'
              : 'Pick Islamy in the list, then allow it.'),
          trailing: TextButton(
              onPressed: () => strip.setEnabled(true),
              child: Text(ar ? 'فتح' : 'Open')),
        ),
      if (strip.active) ...[
        ChoiceRow<int>(
          title: ar ? 'يتكرر كل' : 'Repeat every',
          values: DhikrStrip.intervals,
          selected: strip.intervalMinutes,
          label: (minutes) => ar
              ? '$minutes ${minutes <= 10 ? 'دقائق' : 'دقيقة'}'
              : '$minutes min',
          onSelected: (minutes) => strip.setTiming(interval: minutes),
        ),
        ChoiceRow<int>(
          title: ar ? 'مدة الظهور' : 'Stay on screen',
          values: DhikrStrip.durations,
          selected: strip.seconds,
          label: (seconds) => ar
              ? '$seconds ${seconds <= 10 ? 'ثوانٍ' : 'ثانية'}'
              : '$seconds s',
          onSelected: (seconds) => strip.setTiming(duration: seconds),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48)),
            onPressed: strip.preview,
            child: Text(ar ? 'شاهد الشريط الآن' : 'See it now'),
          ),
        ),
      ],
    ]);
  }
}
