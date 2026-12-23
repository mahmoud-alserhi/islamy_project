import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_qiblah/flutter_qiblah.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/color_resource.dart';
import 'package:islamy/core/analytics/product_analytics.dart';

String qiblahGuidance(double qiblah, bool arabic) {
  final offset = ((qiblah + 180) % 360) - 180;
  final degrees = offset.abs().round();
  if (degrees < 5) return arabic ? 'أنت متجه نحو القبلة' : 'Facing Qiblah';
  return arabic
      ? 'أدر الهاتف ${offset < 0 ? 'مع' : 'عكس'} عقارب الساعة $degrees درجة'
      : 'Turn $degrees degrees ${offset < 0 ? 'clockwise' : 'counterclockwise'}';
}

double qiblahBearing(double latitude, double longitude) {
  const kaabaLatitude = 21.4225;
  const kaabaLongitude = 39.8262;
  final from = latitude * pi / 180;
  final to = kaabaLatitude * pi / 180;
  final difference = (kaabaLongitude - longitude) * pi / 180;
  final y = sin(difference) * cos(to);
  final x = cos(from) * sin(to) - sin(from) * cos(to) * cos(difference);
  return (atan2(y, x) * 180 / pi + 360) % 360;
}

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});
  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> with WidgetsBindingObserver {
  bool hasVibrated = false;
  Future<double>? fallbackBearing;
  late Future<LocationStatus> locationStatus =
      FlutterQiblah.checkLocationStatus();

  @override
  void initState() {
    super.initState();
    ProductAnalytics.instance.track(ProductEvent.qiblahOpened);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    FlutterQiblah().dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) recheckLocation();
  }

  void recheckLocation() {
    setState(() {
      locationStatus = FlutterQiblah.checkLocationStatus();
      fallbackBearing = null;
    });
  }

  Future<double> _loadFallbackBearing() async {
    final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 10)));
    return qiblahBearing(position.latitude, position.longitude);
  }

  Widget _staticBearing(bool ar) => FutureBuilder<double>(
        future: fallbackBearing ??= _loadFallbackBearing(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
                child: Text(ar
                    ? 'تعذّر حساب الاتجاه من الموقع الحالي.'
                    : 'Could not calculate direction from the current location.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final degrees = snapshot.data!.round();
          return Center(
              child: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(AppIcons.qiblah,
                size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text('$degrees°', style: Theme.of(context).textTheme.headlineLarge),
            Text(
                ar
                    ? 'اتجاه القبلة من الشمال الحقيقي. استخدم بوصلة الجهاز؛ الاتجاه هنا لا يتتبع دوران الهاتف.'
                    : 'Qiblah bearing from true north. Use a compass; this reading does not follow phone rotation.',
                textAlign: TextAlign.center),
          ])));
        },
      );

  Widget compassAccess(bool ar) => FutureBuilder<LocationStatus>(
        future: locationStatus,
        builder: (context, status) {
          if (status.hasError) {
            return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(
                  ar ? 'تعذّر التحقق من الموقع.' : 'Could not check location.'),
              TextButton(
                  onPressed: recheckLocation,
                  child: Text(ar ? 'إعادة المحاولة' : 'Try again')),
            ]));
          }
          if (!status.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final issue = status.data!;
          if (!issue.enabled ||
              issue.status == LocationPermission.denied ||
              issue.status == LocationPermission.deniedForever) {
            return Center(
                child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                    ar
                        ? 'تحتاج البوصلة إلى الموقع لتحديد اتجاه القبلة.'
                        : 'The compass needs location to find Qiblah.',
                    textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () async {
                    if (!issue.enabled) {
                      await Geolocator.openLocationSettings();
                    } else if (issue.status ==
                        LocationPermission.deniedForever) {
                      await Geolocator.openAppSettings();
                    } else {
                      await FlutterQiblah.requestPermissions();
                    }
                    if (mounted) recheckLocation();
                  },
                  child: Text(ar
                      ? (issue.status == LocationPermission.denied
                          ? 'السماح بالموقع'
                          : 'فتح الإعدادات')
                      : (issue.status == LocationPermission.denied
                          ? 'Allow location'
                          : 'Open Settings')),
                ),
              ],
            ));
          }
          return compass(ar);
        },
      );

  Widget compass(bool ar) => StreamBuilder<QiblahDirection>(
      stream: FlutterQiblah.qiblahStream,
      builder: (context, snapshot) {
        final accent = Theme.of(context).colorScheme.primary;
        if (snapshot.hasError) {
          return _staticBearing(ar);
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final direction = snapshot.data!;
        final offset = ((direction.qiblah + 180) % 360) - 180;
        final guidance = qiblahGuidance(direction.qiblah, ar);
        if (offset.abs() < 5 && !hasVibrated) {
          hasVibrated = true;
          WidgetsBinding.instance
              .addPostFrameCallback((_) => HapticFeedback.selectionClick());
        } else if (offset.abs() > 7) {
          hasVibrated = false;
        }
        return Semantics(
            label: ar ? 'اتجاه القبلة' : 'Qiblah direction',
            value: guidance,
            child: ExcludeSemantics(
                child: Center(
                    child: Stack(alignment: Alignment.center, children: [
              Container(
                  width: 278,
                  height: 278,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Theme.of(context).colorScheme.surface,
                      border: Border.all(
                          color: Theme.of(context).dividerColor, width: 2))),
              Transform.rotate(
                  angle: -direction.qiblah * pi / 180,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.navigation_rounded, size: 78, color: accent),
                    const SizedBox(height: 48),
                  ])),
              Container(
                  width: 70,
                  height: 70,
                  decoration: const BoxDecoration(
                      color: ColorResource.primary, shape: BoxShape.circle),
                  child: const Icon(Icons.mosque_rounded,
                      color: Colors.white, size: 32)),
            ]))));
      });
  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'اتجاه القبلة' : 'Qiblah direction')),
      body: SafeArea(
          child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
            AnimatedBuilder(
                animation: prayerService,
                builder: (context, _) {
                  final schedule = prayerService.schedule;
                  final next = schedule?.next;
                  return Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                          color: ColorResource.primary,
                          borderRadius: BorderRadius.circular(22)),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(ar ? 'الصلاة القادمة' : 'Next prayer',
                                style:
                                    const TextStyle(color: Color(0xFFD7E9DE))),
                            const SizedBox(height: 6),
                            Text(
                                next == null
                                    ? (ar
                                        ? 'حدّد موقعك من صفحة الصلاة'
                                        : 'Set your location in Prayer')
                                    : '${ar ? next.ar : next.en}  ${schedule!.format(next.time)}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 25,
                                    fontWeight: FontWeight.w700)),
                            if (schedule != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                  ar
                                      ? schedule.locationAr
                                      : schedule.locationEn,
                                  style: const TextStyle(
                                      color: Color(0xFFD7E9DE))),
                            ],
                          ]));
                }),
            const SizedBox(height: 28),
            Text(
                ar
                    ? 'أدر هاتفك باتجاه الكعبة'
                    : 'Turn your phone toward the Kaaba',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 26),
            SizedBox(height: 300, child: compassAccess(ar)),
            const SizedBox(height: 18),
            Text(
                ar
                    ? 'عند توفر البوصلة ستشعر باهتزاز خفيف عند محاذاة القبلة'
                    : 'When the compass is available, a gentle vibration confirms alignment',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium),
          ])),
    );
  }
}
