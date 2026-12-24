import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass_v2/flutter_compass_v2.dart';

const kaabaLatitude = 21.4225;
const kaabaLongitude = 39.8262;

/// Within this many degrees the phone counts as facing the Kaaba.
const qiblahTolerance = 5;

double _radians(double degrees) => degrees * pi / 180;

/// The signed turn from [from] to [to], between -180 and 180.
double shortestTurn(double from, double to) =>
    ((to - from + 540) % 360 + 360) % 360 - 180;

String qiblahGuidance(double qiblah, bool arabic) {
  final offset = ((qiblah + 180) % 360) - 180;
  final degrees = offset.abs().round();
  if (degrees < qiblahTolerance) {
    return arabic ? 'أنت متجه نحو القبلة' : 'Facing Qiblah';
  }
  return arabic
      ? 'أدر الهاتف ${offset < 0 ? 'مع' : 'عكس'} عقارب الساعة $degrees درجة'
      : 'Turn $degrees degrees ${offset < 0 ? 'clockwise' : 'counterclockwise'}';
}

/// Direction of the Kaaba in degrees from true north.
double qiblahBearing(double latitude, double longitude) {
  final from = _radians(latitude);
  final to = _radians(kaabaLatitude);
  final difference = _radians(kaabaLongitude - longitude);
  final y = sin(difference) * cos(to);
  final x = cos(from) * sin(to) - sin(from) * cos(to) * cos(difference);
  return (atan2(y, x) * 180 / pi + 360) % 360;
}

/// Great-circle distance to the Kaaba in kilometres.
double kaabaDistance(double latitude, double longitude) {
  final a = pow(sin(_radians(kaabaLatitude - latitude) / 2), 2) +
      cos(_radians(latitude)) *
          cos(_radians(kaabaLatitude)) *
          pow(sin(_radians(kaabaLongitude - longitude) / 2), 2);
  return 2 * 6371 * asin(sqrt(a));
}

String compassPoint(double degrees, bool arabic) {
  const ar = [
    'الشمال',
    'الشمال الشرقي',
    'الشرق',
    'الجنوب الشرقي',
    'الجنوب',
    'الجنوب الغربي',
    'الغرب',
    'الشمال الغربي',
  ];
  const en = [
    'North',
    'Northeast',
    'East',
    'Southeast',
    'South',
    'Southwest',
    'West',
    'Northwest',
  ];
  return (arabic ? ar : en)[((degrees % 360) / 45).round() % 8];
}

class Heading {
  const Heading(this.degrees, {this.reliable = true});

  /// Where the top of the phone points, from true north.
  final double degrees;

  /// False while the phone reports that its compass needs calibration.
  final bool reliable;
}

/// Compass headings from true north.
///
/// Android reports magnetic north, which differs by several degrees in many
/// countries, so the local magnetic declination is added. iOS already
/// reports true north.
Stream<Heading> trueHeadings(double latitude, double longitude) async* {
  final events = FlutterCompass.events;
  if (events == null) return;
  var declination = 0.0;
  if (defaultTargetPlatform == TargetPlatform.android) {
    try {
      declination = await const MethodChannel('islamy/adhan')
              .invokeMethod<double>('declination',
                  {'latitude': latitude, 'longitude': longitude}) ??
          0;
    } on MissingPluginException {
      declination = 0;
    }
  }
  yield* events.where((event) => event.heading != null).map((event) => Heading(
      (event.heading! + declination + 360) % 360,
      reliable: event.accuracy != null && event.accuracy! <= 30));
}
