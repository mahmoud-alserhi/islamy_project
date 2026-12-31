import 'package:flutter_test/flutter_test.dart';
import 'package:islamy/features/quran/presentation/pages/quran_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('offline tafsir is indexed for direct page lookup', () async {
    final index = await loadOfflineTafsirIndex();
    expect(index.length, greaterThan(6000));
    expect(index['1:1'], isNotEmpty);
    expect(index['114:6'], isNotEmpty);
  });
}
