import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamy/core/constants/icons/app_icons.dart';
import 'package:islamy/core/themes/app_theme.dart';

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark)
  ]) {
    for (final script in ScriptCategory.values) {
      test('$name ${script.name} text uses natural letter spacing', () {
        final text = ThemeData.localize(
                theme, theme.typography.geometryThemeFor(script))
            .textTheme;
        for (final style in [
          text.titleLarge,
          text.titleMedium,
          text.bodyLarge,
          text.bodyMedium,
          text.bodySmall,
          text.labelLarge,
          text.labelSmall,
        ]) {
          expect(style!.letterSpacing ?? 0, 0);
        }
      });
    }
  }

  test('icons follow the platform', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(AppIcons.quran, CupertinoIcons.book_fill);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(AppIcons.quran, Icons.menu_book_rounded);
    debugDefaultTargetPlatformOverride = null;
  });
}
