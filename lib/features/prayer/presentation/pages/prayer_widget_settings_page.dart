import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class PrayerWidgetSettingsPage extends StatefulWidget {
  const PrayerWidgetSettingsPage({super.key});

  @override
  State<PrayerWidgetSettingsPage> createState() =>
      _PrayerWidgetSettingsPageState();
}

class _PrayerWidgetSettingsPageState extends State<PrayerWidgetSettingsPage>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('islamy/unlock_reminder');
  bool battery = false;
  bool steps = false;
  bool istighfar = false;
  bool stepsPermission = false;
  bool stepsAvailable = true;
  bool loading = true;
  bool storageUnavailable = false;
  int istighfarCount = 0;

  bool get ar => Get.locale?.languageCode == 'ar';
  bool get supported =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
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
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    if (!supported) {
      if (mounted) setState(() => loading = false);
      return;
    }
    try {
      final data =
          await _channel.invokeMapMethod<String, dynamic>('widgetOptions');
      if (!mounted) return;
      if (data == null) {
        setState(() {
          loading = false;
          storageUnavailable = true;
        });
        return;
      }
      setState(() {
        storageUnavailable = false;
        battery = data['battery'] == true;
        steps = data['steps'] == true;
        istighfar = data['istighfar'] == true;
        stepsPermission = data['stepsPermission'] == true;
        stepsAvailable = data['stepsAvailable'] == true;
        istighfarCount = (data['istighfarCount'] as num?)?.toInt() ?? 0;
        loading = false;
      });
    } on PlatformException {
      if (mounted) {
        setState(() {
          loading = false;
          storageUnavailable = true;
        });
      }
    } on MissingPluginException {
      if (mounted) {
        setState(() {
          loading = false;
          storageUnavailable = true;
        });
      }
    }
  }

  Future<void> _incrementIstighfar() async {
    try {
      final count = await _channel.invokeMethod<int>('incrementIstighfar');
      if (mounted && count != null) {
        setState(() => istighfarCount = count);
        ProductAnalytics.instance
            .track(ProductEvent.prayerWidgetIstighfarCounted);
      }
    } on PlatformException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message ?? error.code)));
      }
    } on MissingPluginException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(ar
                ? 'هذه الميزة غير متاحة على هذا الجهاز.'
                : 'This feature is unavailable on this device.')));
      }
    }
  }

  Future<void> _save(
      {bool? batteryValue, bool? stepsValue, bool? istighfarValue}) async {
    final nextBattery = batteryValue ?? battery;
    final nextSteps = stepsValue ?? steps;
    final nextIstighfar = istighfarValue ?? istighfar;
    if (nextSteps && !stepsAvailable) return;
    try {
      if (nextSteps && !stepsPermission) {
        await _channel.invokeMethod<void>('requestStepsPermission');
        await _load();
        if (!stepsPermission) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(ar
                    ? 'لم يُسمح بالوصول إلى خطوات المشي. يمكنك تفعيله من إعدادات الحركة واللياقة.'
                    : 'Walking steps access was not allowed. Enable it in Motion & Fitness settings.')));
          }
          return;
        }
      }
      await _channel.invokeMethod<void>('setWidgetOptions', {
        'battery': nextBattery,
        'steps': nextSteps,
        'istighfar': nextIstighfar,
      });
      ProductAnalytics.instance.track(ProductEvent.prayerWidgetOptionChanged);
      if (mounted) {
        setState(() {
          battery = nextBattery;
          steps = nextSteps;
          istighfar = nextIstighfar;
        });
      }
    } on PlatformException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message ?? error.code)));
      }
    } on MissingPluginException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(ar
                ? 'هذه الميزة غير متاحة على هذا الجهاز.'
                : 'This feature is unavailable on this device.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(ar ? 'خيارات الويدجت' : 'Widget options')),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : storageUnavailable
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(ar
                          ? 'تعذّر فتح خيارات الويدجت على هذا الجهاز.'
                          : 'Widget options are unavailable on this device.'),
                    ),
                  )
                : ListView(children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(ar
                          ? 'اختر ما يظهر أسفل مواقيت الصلاة في الويدجت.'
                          : 'Choose what appears below prayer times in the widget.'),
                    ),
                    if (supported) ...[
                      Card(
                          elevation: 0,
                          child: SwitchListTile.adaptive(
                            title: Text(ar ? 'نسبة البطارية' : 'Battery level'),
                            secondary: Icon(AppIcons.battery),
                            value: battery,
                            onChanged: (value) => _save(batteryValue: value),
                          )),
                      Card(
                          elevation: 0,
                          child: SwitchListTile.adaptive(
                            title: Text(ar ? 'خطوات المشي' : 'Walking steps'),
                            subtitle: Text(ar
                                ? stepsAvailable
                                    ? defaultTargetPlatform ==
                                            TargetPlatform.android
                                        ? 'الخطوات التي يسجلها التطبيق اليوم؛ يتطلب إذن النشاط البدني ويعرض إشعار متابعة'
                                        : 'خطوات اليوم؛ يتطلب إذن الحركة واللياقة'
                                    : 'مستشعر الخطوات غير متوفر في هذا الجهاز'
                                : stepsAvailable
                                    ? defaultTargetPlatform ==
                                            TargetPlatform.android
                                        ? 'Steps recorded by the app today; requires activity permission and an ongoing status notification'
                                        : 'Today’s steps; Motion & Fitness access required'
                                    : 'Step sensor is unavailable on this device'),
                            secondary:
                                const Icon(Icons.directions_walk_outlined),
                            value: steps,
                            onChanged: stepsAvailable
                                ? (value) => _save(stepsValue: value)
                                : null,
                          )),
                      Card(
                          elevation: 0,
                          child: SwitchListTile.adaptive(
                            title: Text(
                                ar ? 'عداد الاستغفار' : 'Istighfar counter'),
                            subtitle: Text(ar
                                ? defaultTargetPlatform == TargetPlatform.iOS
                                    ? 'يتجدد يوميًا؛ يمكن زيادته هنا، أو من الويدجت على iOS 17 فما فوق'
                                    : 'يتجدد يوميًا؛ اضغط لزيادته في الويدجت أو هنا'
                                : defaultTargetPlatform == TargetPlatform.iOS
                                    ? 'Resets daily; add here, or from the widget on iOS 17 or later'
                                    : 'Resets daily; tap to add in the widget or here'),
                            secondary: Icon(AppIcons.addCircle),
                            value: istighfar,
                            onChanged: (value) => _save(istighfarValue: value),
                          )),
                      if (istighfar)
                        ListTile(
                          title: Text(ar
                              ? 'استغفار اليوم: $istighfarCount'
                              : 'Istighfar today: $istighfarCount'),
                          trailing: Icon(AppIcons.addCircleFilled),
                          onTap: _incrementIstighfar,
                        ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(ar
                            ? defaultTargetPlatform == TargetPlatform.android
                                ? 'ظهور الويدجت على شاشة القفل يعتمد على دعم إصدار Android وتطبيق شاشة القفل في جهازك.'
                                : 'يمكن إضافة الويدجت إلى شاشة القفل بدءًا من iOS 16. زر زيادة الاستغفار متاح بدءًا من iOS 17.'
                            : defaultTargetPlatform == TargetPlatform.android
                                ? 'Lock screen placement depends on your Android version and lock screen host.'
                                : 'Add the widget to the Lock Screen on iOS 16 or later. The istighfar add button is available on iOS 17 or later.'),
                      ),
                    ] else
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(ar
                            ? 'هذه الخيارات متاحة على Android وiOS.'
                            : 'These options are available on Android and iOS.'),
                      ),
                  ]),
      );
}
