import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamy/core/analytics/product_analytics.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('analytics records only after consent and clears on opt-out', () async {
    SharedPreferences.setMockInitialValues({});
    final analytics = ProductAnalytics.instance;
    await analytics.initialize();
    expect(analytics.enabled, isFalse);
    analytics.track(ProductEvent.mushafOpened);
    expect(analytics.counts, isEmpty);

    await analytics.setEnabled(true);
    analytics.track(ProductEvent.mushafOpened);
    analytics.track(ProductEvent.mushafOpened);
    await analytics.flush();
    expect(analytics.counts.values.single, 2);
    expect(analytics.reportJson(), contains('mushafOpened'));
    await analytics.initialize();
    expect(analytics.counts.values.single, 2);

    await analytics.setEnabled(false);
    expect(analytics.counts, isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('product_analytics_counts_v1'), isNull);

    final today = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    await prefs.setBool('product_analytics_enabled_v1', true);
    await prefs.setString(
        'product_analytics_counts_v1',
        jsonEncode({
          '2000-01-01/mushafOpened': 4,
          '$today/mushafOpened': 2,
          '$today/unrecognizedEvent': 8,
          '2099-01-01/mushafOpened': 6,
        }));
    await analytics.initialize();
    expect(analytics.counts, {'$today/mushafOpened': 2});
    expect(jsonDecode(prefs.getString('product_analytics_counts_v1')!),
        {'$today/mushafOpened': 2});
  });
}
