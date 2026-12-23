import 'dart:convert';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/analytics/product_analytics.dart';

class PersonalRemindersPage extends StatefulWidget {
  const PersonalRemindersPage({super.key});
  @override
  State<PersonalRemindersPage> createState() => _PersonalRemindersPageState();
}

class _PersonalRemindersPageState extends State<PersonalRemindersPage>
    with WidgetsBindingObserver {
  static const key = 'personal_dhikr_reminders';
  static const platform = MethodChannel('islamy/unlock_reminder');
  final reminders = <String>[];
  bool enabled = false;
  bool permissionGranted = false;
  static const suggestions = [
    'سُبْحَانَ اللهِ وَبِحَمْدِهِ',
    'أَسْتَغْفِرُ اللهَ وَأَتُوبُ إِلَيْهِ',
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ'
  ];

  @override
  void initState() {
    super.initState();
    ProductAnalytics.instance.track(ProductEvent.remindersOpened);
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _configureOverlay();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    final restored = <String>[];
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          restored.addAll(
              decoded.whereType<String>().where((item) => item.isNotEmpty));
        }
      } on FormatException {
        // Keep the screen usable if local preference data is damaged.
      }
    }
    if (!mounted) return;
    setState(() {
      enabled = prefs.getBool('personal_dhikr_enabled') ?? false;
      reminders
        ..clear()
        ..addAll(restored);
    });
    await _configureOverlay();
  }

  Future<void> _save({bool requestPermission = false}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(reminders));
    await prefs.setBool('personal_dhikr_enabled', enabled);
    await _configureOverlay(requestIfNeeded: requestPermission);
  }

  Future<void> _configureOverlay({bool requestIfNeeded = false}) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      final granted =
          await platform.invokeMethod<bool>('permissionGranted') ?? false;
      if (mounted) setState(() => permissionGranted = granted);
      await platform.invokeMethod<void>('configure', {
        'enabled': enabled && granted && reminders.isNotEmpty,
        'entries': reminders
      });
      if (enabled && !granted && requestIfNeeded) {
        await platform.invokeMethod<void>('requestPermission');
      }
    } on PlatformException catch (error) {
      debugPrint('Unlock reminder setup failed: $error');
    }
  }

  Future<void> _add([String? suggestion]) async {
    final controller = TextEditingController(text: suggestion);
    final ar = Get.locale?.languageCode == 'ar';
    final text = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
              title: Text(ar ? 'أضف ذكرًا أو دعاءً' : 'Add dhikr or dua'),
              content: TextField(
                  controller: controller,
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
    setState(() => reminders.add(text));
    await _save();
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
          title: Text(defaultTargetPlatform == TargetPlatform.iOS
              ? (ar ? 'أذكاري' : 'My dhikr')
              : (ar ? 'تذكيراتي' : 'My Reminders'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (!kIsWeb && Platform.isAndroid)
          Card(
              elevation: 0,
              child: SwitchListTile(
                  title: Text(
                      ar ? 'شريط ذكر عند فتح القفل' : 'Dhikr strip on unlock'),
                  subtitle: Text(permissionGranted
                      ? (ar
                          ? 'يظهر لسبع ثوانٍ دون صوت، مع إشعار خدمة مستمر'
                          : 'Shows for seven seconds silently, with an ongoing service notification')
                      : (ar
                          ? 'يتطلب إذن الظهور فوق التطبيقات وخدمة بالخلفية'
                          : 'Requires overlay permission and a background service')),
                  value: enabled,
                  onChanged: (value) async {
                    setState(() => enabled = value);
                    await _save(requestPermission: value);
                  })),
        const SizedBox(height: 12),
        Text(ar ? 'أذكاري وأدعيتي' : 'My dhikr and duas',
            style: Theme.of(context).textTheme.titleMedium),
        ...reminders.asMap().entries.map((entry) => Card(
            elevation: 0,
            child: ListTile(
              title: Text(entry.value,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(fontFamily: 'Amiri', fontSize: 20)),
              trailing: IconButton(
                  icon: Icon(AppIcons.delete),
                  tooltip: ar ? 'حذف الذكر المحفوظ' : 'Delete saved dhikr',
                  onPressed: () async {
                    if (!await _confirmDelete(ar) || !mounted) return;
                    setState(() => reminders.removeAt(entry.key));
                    await _save();
                    ProductAnalytics.instance
                        .track(ProductEvent.reminderRemoved);
                  }),
            ))),
        const SizedBox(height: 12),
        Text(ar ? 'أضف من الأذكار الشائعة' : 'Add a suggested dhikr'),
        ...suggestions.map((text) => Card(
            elevation: 0,
            child: ListTile(
              title: Text(text,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(fontFamily: 'Amiri', fontSize: 19)),
              trailing: Icon(AppIcons.add),
              onTap: () => _add(text),
            ))),
      ]),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _add(),
          icon: Icon(AppIcons.add),
          label: Text(ar ? 'إضافة دعاء' : 'Add dua')),
    );
  }
}
