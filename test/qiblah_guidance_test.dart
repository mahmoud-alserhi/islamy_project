import 'package:flutter_test/flutter_test.dart';
import 'package:islamy/features/qiblahCompass/presentation/pages/q_new.dart';

void main() {
  test('Qiblah guidance uses the shortest rotation in either direction', () {
    expect(qiblahGuidance(270, false), 'Turn 90 degrees clockwise');
    expect(qiblahGuidance(90, false), 'Turn 90 degrees counterclockwise');
    expect(qiblahGuidance(359, true), 'أنت متجه نحو القبلة');
  });

  test('static Qiblah fallback gives a true-north bearing', () {
    expect(qiblahBearing(31.7683, 35.2137), closeTo(157, 2));
    expect(qiblahBearing(51.5072, -0.1276), closeTo(119, 2));
  });
}
