import 'dart:math';

import 'package:flutter/material.dart';
import 'package:islamy/core/themes/color_resource.dart';

/// A compass card that turns with the world: north stays north, the Kaaba sits
/// on the rim at its bearing, and the notch at the top is the phone itself.
class QiblaDial extends StatelessWidget {
  const QiblaDial({
    super.key,
    required this.heading,
    required this.bearing,
    required this.aligned,
    required this.arabic,
  });

  final double heading, bearing;
  final bool aligned, arabic;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        painter: _DialPainter(
          heading: heading,
          bearing: bearing,
          aligned: aligned,
          arabic: arabic,
          surface: colors.surface,
          ink: colors.onSurface,
          quiet: colors.onSurfaceVariant,
          accent: colors.primary,
          north: dark ? const Color(0xFFF0958C) : ColorResource.error,
          line: Theme.of(context).dividerColor,
          textStyle: Theme.of(context).textTheme.titleMedium!,
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.heading,
    required this.bearing,
    required this.aligned,
    required this.arabic,
    required this.surface,
    required this.ink,
    required this.quiet,
    required this.accent,
    required this.north,
    required this.line,
    required this.textStyle,
  });

  final double heading, bearing;
  final bool aligned, arabic;
  final Color surface, ink, quiet, accent, north, line;
  final TextStyle textStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final notch = size.width * .05;
    final radius = size.width / 2 - notch;
    Offset on(double degrees, double distance) {
      final angle = (degrees - heading - 90) * pi / 180;
      return centre + Offset(cos(angle), sin(angle)) * distance;
    }

    canvas.drawCircle(
        centre + const Offset(0, 6),
        radius,
        Paint()
          ..color = Colors.black.withValues(alpha: .08)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
    canvas.drawCircle(centre, radius, Paint()..color = surface);
    canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = aligned ? 5 : 1.5
          ..color = aligned ? accent : line);

    // The lit slice between where the phone points and the Kaaba.
    if (!aligned) {
      final turn = ((bearing - heading + 540) % 360) - 180;
      canvas.drawArc(
          Rect.fromCircle(center: centre, radius: radius - 1),
          -pi / 2,
          turn * pi / 180,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round
            ..color = ColorResource.secondary);
    }

    for (var degree = 0; degree < 360; degree += 5) {
      final major = degree % 30 == 0;
      canvas.drawLine(
          on(degree.toDouble(), radius - 12),
          on(degree.toDouble(), radius - (major ? 24 : 18)),
          Paint()
            ..strokeWidth = major ? 2 : 1
            ..strokeCap = StrokeCap.round
            ..color = major ? quiet : quiet.withValues(alpha: .4));
    }

    final letters =
        arabic ? const ['ش', 'ق', 'ج', 'غ'] : const ['N', 'E', 'S', 'W'];
    for (var i = 0; i < 4; i++) {
      // The needle would cross a letter that shares its direction.
      if ((((i * 90 - bearing + 540) % 360) - 180).abs() < 14) continue;
      final label = TextPainter(
        text: TextSpan(
            text: letters[i],
            style: textStyle.copyWith(
                fontSize: size.width * .062,
                fontWeight: FontWeight.w700,
                color: i == 0 ? north : ink)),
        textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
      )..layout();
      label.paint(
          canvas,
          on(i * 90, size.width * .25) -
              Offset(label.width / 2, label.height / 2));
      label.dispose();
    }

    // The way to the Kaaba: a needle from the centre to the marker.
    final marker = on(bearing, size.width * .36);
    final direction = (marker - centre) / (marker - centre).distance;
    final side = Offset(-direction.dy, direction.dx);
    final tip = marker - direction * size.width * .075;
    final needle = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo((centre + side * size.width * .035).dx,
          (centre + side * size.width * .035).dy)
      ..lineTo((centre - direction * size.width * .05).dx,
          (centre - direction * size.width * .05).dy)
      ..lineTo((centre - side * size.width * .035).dx,
          (centre - side * size.width * .035).dy)
      ..close();
    canvas.drawPath(needle, Paint()..color = accent);
    canvas.drawCircle(centre, size.width * .017, Paint()..color = surface);
    _kaaba(canvas, marker, size.width * .1);

    // The phone: a fixed notch at the top.
    final top = Offset(centre.dx, centre.dy - radius);
    canvas.drawPath(
        Path()
          ..moveTo(top.dx, top.dy + notch * .55)
          ..lineTo(top.dx - notch * .7, top.dy - notch * .75)
          ..lineTo(top.dx + notch * .7, top.dy - notch * .75)
          ..close(),
        Paint()..color = aligned ? accent : ColorResource.secondary);
  }

  void _kaaba(Canvas canvas, Offset centre, double side) {
    // Ivory in both themes, or the black cube would sink into a dark dial.
    canvas.drawCircle(
        centre, side * .82, Paint()..color = ColorResource.accent);
    canvas.drawCircle(
        centre,
        side * .82,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = accent);
    final cube = Rect.fromCenter(center: centre, width: side, height: side);
    canvas.drawRRect(RRect.fromRectAndRadius(cube, Radius.circular(side * .1)),
        Paint()..color = const Color(0xFF1C2320));
    canvas.drawRect(
        Rect.fromLTWH(cube.left, cube.top + side * .24, side, side * .13),
        Paint()..color = const Color(0xFFE2BE7C));
    canvas.drawRect(
        Rect.fromLTWH(centre.dx + side * .1, cube.top + side * .55, side * .2,
            side * .45),
        Paint()..color = const Color(0xFFE2BE7C));
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.heading != heading ||
      old.bearing != bearing ||
      old.aligned != aligned ||
      old.surface != surface ||
      old.arabic != arabic;
}
