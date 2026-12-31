import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/prayer/city_picker.dart';
import 'package:islamy/core/prayer/prayer_service.dart';
import 'package:islamy/core/themes/color_resource.dart';
import 'package:islamy/core/widgets/readable_content.dart';

import '../../domain/qibla.dart';
import '../widgets/qibla_dial.dart';

export '../../domain/qibla.dart' show qiblahBearing, qiblahGuidance;

typedef HeadingSource = Stream<Heading> Function(
    double latitude, double longitude);

/// Isolated as left-to-right, or the sign jumps before the number in Arabic.
String _degrees(int value) => '\u2066$value°\u2069';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key, this.headings = trueHeadings});
  final HeadingSource headings;

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// Phones without a compass stay silent, so stop waiting after this.
  static const _sensorPatience = Duration(seconds: 4);

  StreamSubscription<Heading>? _headings;
  Timer? _patience;
  late final Ticker _ticker;
  Duration _lastFrame = Duration.zero;

  double? _latitude, _longitude;
  double _target = 0;
  double? _shown;
  bool _reliable = true;
  DateTime? _unreliableSince;
  bool _noSensor = false;
  bool _aligned = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_ease);
    ProductAnalytics.instance.track(ProductEvent.qiblahOpened);
    WidgetsBinding.instance.addObserver(this);
    prayerService.addListener(_placeChanged);
    _placeChanged();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    prayerService.removeListener(_placeChanged);
    _patience?.cancel();
    _headings?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _latitude != null) _listen();
    if (state == AppLifecycleState.paused) {
      _headings?.cancel();
      _ticker.stop();
    }
  }

  void _placeChanged() {
    final place = prayerService.place;
    if (place == null ||
        (place.latitude == _latitude && place.longitude == _longitude)) {
      return;
    }
    setState(() {
      _latitude = place.latitude;
      _longitude = place.longitude;
    });
    _listen();
  }

  void _listen() {
    _headings?.cancel();
    _patience?.cancel();
    _patience = Timer(_sensorPatience, () {
      if (mounted && _shown == null) setState(() => _noSensor = true);
    });
    _headings = widget.headings(_latitude!, _longitude!).listen(_onHeading,
        onError: (Object _) {
      if (mounted) setState(() => _noSensor = true);
    });
  }

  void _onHeading(Heading heading) {
    _target = heading.degrees;
    // Sensors report a brief low accuracy at start, so wait before asking
    // the user to calibrate.
    if (heading.reliable) {
      _unreliableSince = null;
    } else {
      _unreliableSince ??= DateTime.now();
    }
    final reliable = _unreliableSince == null ||
        DateTime.now().difference(_unreliableSince!) <
            const Duration(milliseconds: 1500);
    if (_shown == null || reliable != _reliable) {
      setState(() {
        _noSensor = false;
        _shown ??= _target;
        _reliable = reliable;
      });
      _checkAlignment();
    }
    if (!_ticker.isActive) {
      _lastFrame = Duration.zero;
      _ticker.start();
    }
  }

  /// Follows the sensor smoothly the short way round, so the dial neither
  /// jitters nor spins when the heading crosses north.
  void _ease(Duration elapsed) {
    final seconds = (elapsed - _lastFrame).inMicroseconds / 1e6;
    _lastFrame = elapsed;
    final shown = _shown;
    if (shown == null) return;
    final turn = shortestTurn(shown, _target);
    if (turn.abs() < .05) {
      _ticker.stop();
      return;
    }
    setState(
        () => _shown = (shown + turn * (1 - exp(-seconds / .12)) + 360) % 360);
    _checkAlignment();
  }

  void _checkAlignment() {
    final offset = shortestTurn(_shown!, _bearing).abs();
    // A wider exit keeps the state from flickering at the edge.
    final aligned = offset < (_aligned ? qiblahTolerance + 2 : qiblahTolerance);
    if (aligned == _aligned) return;
    setState(() => _aligned = aligned);
    if (aligned) HapticFeedback.mediumImpact();
  }

  double get _bearing => qiblahBearing(_latitude!, _longitude!);

  Future<void> _useLocation() async {
    setState(() => _locating = true);
    final issue = prayerService.locationIssue;
    if (issue == PrayerLocationIssue.servicesDisabled) {
      await Geolocator.openLocationSettings();
    } else if (issue == PrayerLocationIssue.permissionPermanentlyDenied) {
      await Geolocator.openAppSettings();
    } else {
      await prayerService.chooseCity(null);
    }
    if (mounted) setState(() => _locating = false);
  }

  @override
  Widget build(BuildContext context) {
    final ar = Get.locale?.languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'اتجاه القبلة' : 'Qiblah direction')),
      body: SafeArea(
          child: ReadableContent(
              maxWidth: 520,
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  children:
                      _latitude == null ? _needsPlace(ar) : _compass(ar)))),
    );
  }

  List<Widget> _needsPlace(bool ar) {
    final text = Theme.of(context).textTheme;
    return [
      const SizedBox(height: 40),
      Icon(AppIcons.location,
          size: 52, color: Theme.of(context).colorScheme.primary),
      const SizedBox(height: 20),
      Text(ar ? 'أين أنت الآن؟' : 'Where are you?',
          textAlign: TextAlign.center,
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Text(
          ar
              ? 'نحتاج موقعك أو مدينتك لحساب اتجاه الكعبة.'
              : 'Your location or city is needed to find the Kaaba.',
          textAlign: TextAlign.center,
          style: text.bodyMedium),
      const SizedBox(height: 24),
      FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          onPressed: _locating ? null : _useLocation,
          icon: _locating
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(AppIcons.myLocation),
          label: Text(ar ? 'استخدم موقعي' : 'Use my location')),
      TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(44, 48)),
          onPressed: () => showCityPicker(context),
          child: Text(ar ? 'اختيار مدينة' : 'Choose a city')),
    ];
  }

  List<Widget> _compass(bool ar) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final shown = _shown;
    final live = shown != null && !_noSensor;
    final heading = live ? shown : 0.0;
    final turn = shortestTurn(heading, _bearing);
    final guidance = qiblahGuidance(-turn, ar);
    final degrees = turn.abs().round();

    final Widget status;
    if (_noSensor) {
      status = _message(
          Icons.explore_off_outlined,
          ar ? 'لا توجد بوصلة في هذا الهاتف' : 'This phone has no compass',
          ar
              ? 'اتجه نحو ${compassPoint(_bearing, ar)} (${_degrees(_bearing.round())} من الشمال). الدائرة هنا ثابتة وأعلاها الشمال.'
              : 'Face ${compassPoint(_bearing, ar)} (${_bearing.round()}° from north). The dial is fixed with north at the top.');
    } else if (!live) {
      status = SizedBox(
          height: 64,
          child: Center(
              child: Text(ar ? 'نقرأ البوصلة…' : 'Reading the compass…',
                  style: text.titleMedium)));
    } else {
      status = AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
            color: _aligned ? ColorResource.primary : colors.surface,
            borderRadius: BorderRadius.circular(18)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(
              _aligned
                  ? AppIcons.selected
                  // Physical directions: never mirrored in Arabic.
                  : turn > 0
                      ? Icons.rotate_right_rounded
                      : Icons.rotate_left_rounded,
              textDirection: TextDirection.ltr,
              size: 28,
              color: _aligned ? Colors.white : ColorResource.secondary),
          const SizedBox(width: 12),
          Flexible(
              child: Text(
                  _aligned
                      ? guidance
                      : ar
                          ? 'أدر الهاتف ${turn > 0 ? 'يمينًا' : 'يسارًا'} ${_degrees(degrees)}'
                          : 'Turn ${turn > 0 ? 'right' : 'left'} $degrees°',
                  textAlign: TextAlign.center,
                  style: text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: _aligned ? Colors.white : null))),
        ]),
      );
    }

    final schedule = prayerService.schedule;
    final distance = kaabaDistance(_latitude!, _longitude!).round();
    return [
      Semantics(
          liveRegion: _aligned,
          label: ar ? 'اتجاه القبلة' : 'Qiblah direction',
          value: live ? guidance : null,
          child: ExcludeSemantics(excluding: live, child: status)),
      const SizedBox(height: 22),
      ExcludeSemantics(
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: QiblaDial(
                      heading: heading,
                      bearing: _bearing,
                      aligned: live && _aligned,
                      arabic: ar)))),
      const SizedBox(height: 22),
      if (live && !_reliable) ...[
        _message(
            Icons.all_inclusive_rounded,
            ar ? 'البوصلة تحتاج معايرة' : 'The compass needs calibration',
            ar
                ? 'حرّك الهاتف في الهواء على شكل رقم 8 عدة مرات، بعيدًا عن المعادن والمغناطيس.'
                : 'Move the phone in a figure 8 a few times, away from metal and magnets.'),
        const SizedBox(height: 14),
      ],
      Row(children: [
        Expanded(
            child: _fact(ar ? 'زاوية القبلة' : 'Qiblah bearing',
                '${_bearing.round()}°', compassPoint(_bearing, ar))),
        Container(width: 1, height: 52, color: Theme.of(context).dividerColor),
        Expanded(
            child: _fact(
                ar ? 'المسافة إلى الكعبة' : 'Distance to the Kaaba',
                ar ? '$distance كم' : '$distance km',
                schedule == null
                    ? ''
                    : ar
                        ? schedule.locationAr
                        : schedule.locationEn)),
      ]),
      const SizedBox(height: 18),
      Text(
          ar
              ? 'ضع الهاتف مستويًا. يهتز عندما تتجه نحو الكعبة.'
              : 'Hold the phone flat. It vibrates when you face the Kaaba.',
          textAlign: TextAlign.center,
          style: text.bodyMedium),
      TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(44, 48)),
          onPressed: () => showCityPicker(context),
          child: Text(ar ? 'تغيير الموقع' : 'Change location')),
    ];
  }

  Widget _fact(String label, String value, String detail) {
    final text = Theme.of(context).textTheme;
    return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(children: [
          Text(label, textAlign: TextAlign.center, style: text.bodySmall),
          const SizedBox(height: 4),
          Text(value,
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          Text(detail, textAlign: TextAlign.center, style: text.bodySmall),
        ]));
  }

  Widget _message(IconData icon, String title, String body) {
    final text = Theme.of(context).textTheme;
    return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: ColorResource.secondary.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(16)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: ColorResource.secondary, size: 28),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: text.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(body, style: text.bodyMedium),
              ])),
        ]));
  }
}
