import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

import 'color_resource.dart';

class AppTheme {
  /// Material's default tracking looks loose in San Francisco and pulls joined
  /// Arabic letters apart, so every script uses the font's own spacing.
  static final Typography _typography = () {
    final base = Typography.material2021(platform: defaultTargetPlatform);
    return base.copyWith(
      englishLike: base.englishLike.apply(letterSpacingFactor: 0),
      dense: base.dense.apply(letterSpacingFactor: 0),
      tall: base.tall.apply(letterSpacingFactor: 0),
    );
  }();

  static final ThemeData light = ThemeData(
    typography: _typography,
    cupertinoOverrideTheme:
        const CupertinoThemeData(primaryColor: ColorResource.primary),
    primaryColor: ColorResource.primary,
    brightness: Brightness.light,
    scaffoldBackgroundColor: ColorResource.background,
    fontFamily: defaultTargetPlatform == TargetPlatform.iOS ? null : 'Avenir',
    useMaterial3: true,
    cardColor: ColorResource.white,
    dividerColor: ColorResource.lightGray,
    hintColor: ColorResource.mediumGray,
    appBarTheme: AppBarTheme(
      backgroundColor: ColorResource.white,
      foregroundColor: ColorResource.black,
      elevation: 0,
      centerTitle: defaultTargetPlatform == TargetPlatform.iOS,
      toolbarHeight: defaultTargetPlatform == TargetPlatform.iOS ? 44 : null,
      surfaceTintColor: Colors.transparent,
    ),
    textTheme: TextTheme(
      displayLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: ColorResource.black,
      ),
      headlineLarge: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: ColorResource.black,
      ),
      bodyMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: ColorResource.mediumGray,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ColorResource.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: ColorResource.lightGray),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: ColorResource.lightGray),
      ),
    ),
    colorScheme: ColorScheme.light(
      primary: ColorResource.primary,
      secondary: ColorResource.secondary,
      onSecondary: ColorResource.black,
      surface: ColorResource.white,
      surfaceContainerHighest: ColorResource.background,
      onSurface: ColorResource.black,
      onSurfaceVariant: ColorResource.mediumGray,
      secondaryContainer: ColorResource.accent,
      onSecondaryContainer: ColorResource.onAccent,
      outline: ColorResource.outline,
      outlineVariant: ColorResource.lightGray,
    ),
  );

  static final ThemeData dark = ThemeData(
    typography: _typography,
    cupertinoOverrideTheme:
        const CupertinoThemeData(primaryColor: ColorResource.primaryDarkMode),
    primaryColor: ColorResource.primaryDarkMode,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: ColorResource.backgroundDark,
    fontFamily: defaultTargetPlatform == TargetPlatform.iOS ? null : 'Avenir',
    useMaterial3: true,
    cardColor: ColorResource.cardBackgroundDark,
    dividerColor: ColorResource.borderGrayDark,
    hintColor: ColorResource.mediumGrayDark,
    appBarTheme: AppBarTheme(
      backgroundColor: ColorResource.surfaceDark,
      foregroundColor: ColorResource.white,
      elevation: 0,
      centerTitle: defaultTargetPlatform == TargetPlatform.iOS,
      toolbarHeight: defaultTargetPlatform == TargetPlatform.iOS ? 44 : null,
      surfaceTintColor: Colors.transparent,
    ),
    textTheme: TextTheme(
      displayLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: ColorResource.white,
      ),
      headlineLarge: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: ColorResource.white,
      ),
      bodyMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: ColorResource.mediumGrayDark,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ColorResource.surfaceDark,
      contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: ColorResource.borderGrayDark),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: ColorResource.borderGrayDark),
      ),
    ),
    colorScheme: ColorScheme.dark(
      primary: ColorResource.primaryDarkMode,
      secondary: ColorResource.secondary,
      onSecondary: ColorResource.black,
      surface: ColorResource.surfaceDark,
      surfaceContainerHighest: ColorResource.cardBackgroundDark,
      onSurface: ColorResource.white,
      onSurfaceVariant: ColorResource.mediumGrayDark,
      secondaryContainer: ColorResource.accentDark,
      onSecondaryContainer: ColorResource.accent,
      outline: ColorResource.outlineDark,
      outlineVariant: ColorResource.borderGrayDark,
    ),
  );
}
