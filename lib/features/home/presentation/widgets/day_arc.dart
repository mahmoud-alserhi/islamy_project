import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:islamy/core/prayer/adhan_plan.dart';
import 'package:islamy/core/prayer/prayer_service.dart';

/// How long until [target], in words a person would say.
String remainingText(Duration left, bool ar) {
  final minutes = max(0, (left.inSeconds / 60).ceil());
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (!ar) {
    if (minutes == 0) return 'now';
    return ['in', if (hours > 0) '$hours h', if (rest > 0) '$rest min']
        .join(' ');
  }
  if (minutes == 0) return 'الآن';
  String count(int n, String one, String two, String few, String many) =>
      switch (n) {
        1 => one,
        2 => two,
        >= 3 && <= 10 => '$n $few',
        _ => '$n $many',
      };
  return 'بعد ${[
    if (hours > 0) count(hours, 'ساعة', 'ساعتين', 'ساعات', 'ساعة'),
    if (rest > 0) count(rest, 'دقيقة', 'دقيقتين', 'دقائق', 'دقيقة'),
  ].join(' و')}';
}

enum DayPhase {
  night([Color(0xFF0C1F2B), Color(0xFF12382F)]),
  dawn([Color(0xFF17384A), Color(0xFF3B655E)]),
  day([Color(0xFF0D5444), Color(0xFF1B7660)]),
  goldenHour([Color(0xFF7A5418), Color(0xFF2F5A43)]),
  dusk([Color(0xFF5B2F3F), Color(0xFF1D3A44)]);

  const DayPhase(this.sky);
  final List<Color> sky;

  static DayPhase at(PrayerSchedule schedule, DateTime now) {
    DateTime time(int index) => schedule.entries[index].time;
    if (now.isBefore(time(0))) return night;
    if (now.isBefore(time(1))) return dawn;
    if (now.isBefore(time(3))) return day;
    if (now.isBefore(time(4))) return goldenHour;
    if (now.isBefore(time(5))) return dusk;
    return night;
  }
}

/// The home hero: today's prayers along the path of the sun, under a sky that
/// follows the time of day.
class DayArc extends StatefulWidget {
  const DayArc(
      {super.key,
      required this.schedule,
      required this.arabic,
      required this.onTap,
      this.now});
  final PrayerSchedule schedule;
  final bool arabic;
  final VoidCallback onTap;
  final DateTime Function()? now;

  @override
  State<DayArc> createState() => _DayArcState();
}

class _DayArcState extends State<DayArc> {
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    _clock =
        Timer.periodic(const Duration(seconds: 15), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.now?.call() ?? DateTime.now();
    final schedule = widget.schedule;
    final ar = widget.arabic;
    final next = schedule.nextAt(now);
    final sky = DayPhase.at(schedule, now).sky;
    final name = ar ? next.ar : next.en;
    final left = remainingText(next.time.difference(now), ar);
    const quiet = Color(0xFFDCE9E2);
    return Semantics(
      button: true,
      label: ar
          ? 'الصلاة القادمة $name الساعة ${schedule.format(next.time)}، $left'
          : 'Next prayer $name at ${schedule.format(next.time)}, $left',
      onTap: widget.onTap,
      child: ExcludeSemantics(
        child: Material(
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: sky)),
            child: InkWell(
              onTap: widget.onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                child: Column(children: [
                  SizedBox(
                    height: 118,
                    width: double.infinity,
                    child: CustomPaint(
                        painter: _ArcPainter(schedule, now, next, ar,
                            DefaultTextStyle.of(context).style)),
                  ),
                  const SizedBox(height: 10),
                  Text(name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w600)),
                  Text(schedule.format(next.time),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 46,
                          height: 1.15,
                          fontWeight: FontWeight.w700)),
                  Text(left,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Color(0xFFF2D9A6),
                          fontSize: 17,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text(ar ? schedule.locationAr : schedule.locationEn,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: quiet, fontSize: 14)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.schedule, this.now, this.next, this.arabic, this.style);
  final PrayerSchedule schedule;
  final DateTime now;
  final PrayerEntry next;
  final bool arabic;
  final TextStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final fajr = schedule.entries.first.time;
    final isha = schedule.entries.last.time;
    final day = isha.difference(fajr).inSeconds;
    const side = 24.0;
    const top = 16.0;
    final bottom = size.height - 26;

    // The day runs in reading direction: right to left in Arabic.
    Offset at(double fraction) {
      final x = side + (size.width - side * 2) * fraction;
      final y = bottom - sin(pi * fraction) * (bottom - top);
      return Offset(arabic ? size.width - x : x, y);
    }

    double fraction(DateTime time) =>
        (time.difference(fajr).inSeconds / day).clamp(0.0, 1.0);

    Path arc(double end) {
      final path = Path()..moveTo(at(0).dx, at(0).dy);
      for (var i = 1; i <= 60; i++) {
        final point = at(end * i / 60);
        path.lineTo(point.dx, point.dy);
      }
      return path;
    }

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;
    canvas.drawPath(
        arc(1), stroke..color = Colors.white.withValues(alpha: .28));
    final current = fraction(now);
    if (current > 0) {
      canvas.drawPath(arc(current), stroke..color = const Color(0xFFF2D9A6));
    }

    for (final slot in PrayerSlot.values) {
      final entry = schedule.entries.firstWhere((e) => e.en == slot.en);
      final point = at(fraction(entry.time));
      final upcoming = identical(entry, next);
      final passed = !entry.time.isAfter(now);
      canvas.drawCircle(
          point,
          upcoming ? 6 : 4,
          Paint()
            ..color = passed || upcoming
                ? const Color(0xFFF2D9A6)
                : Colors.white.withValues(alpha: .6));
      final label = TextPainter(
        text: TextSpan(
            text: arabic ? slot.ar : slot.en,
            style: style.copyWith(
                color: upcoming ? Colors.white : const Color(0xFFDCE9E2),
                fontSize: 11.5,
                fontWeight: upcoming ? FontWeight.w700 : FontWeight.w500)),
        textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
      )..layout();
      // On the way down the arc passes beside the label, so the label moves
      // to the inner side of its point.
      final descending = fraction(entry.time) > .6 && slot != PrayerSlot.isha;
      final x = !descending
          ? point.dx - label.width / 2
          : arabic
              ? point.dx - 6
              : point.dx + 6 - label.width;
      label.paint(
          canvas,
          Offset(
              x.clamp(0, size.width - label.width).toDouble(), point.dy + 9));
      label.dispose();
    }

    // The sun, or the moon once Isha has begun.
    final body = at(current);
    final night = current == 0 || current == 1;
    canvas.drawCircle(
        body,
        15,
        Paint()
          ..color = const Color(0xFFF2D9A6).withValues(alpha: night ? .18 : .34)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    if (night) {
      final moon = Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: body, radius: 9)),
          Path()
            ..addOval(Rect.fromCircle(
                center: body + const Offset(4.5, -3), radius: 7.5)));
      canvas.drawPath(moon, Paint()..color = const Color(0xFFF4E8CC));
    } else {
      canvas.drawCircle(body, 9, Paint()..color = const Color(0xFFF7D78F));
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.now != now || old.schedule != schedule || old.arabic != arabic;
}
