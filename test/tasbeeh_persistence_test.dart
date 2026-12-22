import 'package:flutter_test/flutter_test.dart';
import 'package:islamy/features/tasbeeh/presentation/pages/tasbeeh_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('tasbeeh restores the next dhikr and cumulative count', () async {
    SharedPreferences.setMockInitialValues({});
    final first = TasbeehController();
    await first.progressLoaded;
    for (var i = 0; i < 33; i++) {
      await first.increment();
    }
    expect(first.currentDhikrIndex.value, 1);
    expect(first.count.value, 0);
    expect(first.totalCount.value, 33);

    final reopened = TasbeehController();
    await reopened.progressLoaded;
    expect(reopened.currentDhikrIndex.value, 1);
    expect(reopened.target.value, 33);
    expect(reopened.count.value, 0);
    expect(reopened.totalCount.value, 33);

    await reopened.increment();
    final again = TasbeehController();
    await again.progressLoaded;
    expect(again.count.value, 1);
    expect(again.totalCount.value, 34);

    await again.reset();
    final reset = TasbeehController();
    await reset.progressLoaded;
    expect(reset.currentDhikrIndex.value, 0);
    expect(reset.count.value, 0);
    expect(reset.totalCount.value, 0);
  });
}
