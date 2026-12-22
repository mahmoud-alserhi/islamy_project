import 'dart:io';

// ignore_for_file: avoid_print

/// سكربت لإعداد هيكلية المجلدات للمشروع بناءً على Clean Architecture و GetX.
void main() {
  print('--- بدء إعداد هيكلية المشروع ---');

  final folders = [
    'lib/core/constants',
    'lib/core/di',
    'lib/core/error',
    'lib/core/network',
    'lib/core/prefs',
    'lib/core/routes',
    'lib/core/themes',
    'lib/core/utils',
    'lib/core/widgets',
    'lib/core/localization_app',
    'lib/features/auth/data/datasources',
    'lib/features/auth/data/models',
    'lib/features/auth/data/repositories',
    'lib/features/auth/domain/entities',
    'lib/features/auth/domain/repositories',
    'lib/features/auth/domain/usecases',
    'lib/features/auth/presentation/controllers',
    'lib/features/auth/presentation/pages',
    'lib/features/auth/presentation/widgets',
    'assets/images',
    'assets/icons',
    'assets/font',
  ];

  for (final folder in folders) {
    final directory = Directory(folder);
    if (!directory.existsSync()) {
      directory.createSync(recursive: true);
      print('✅ تم إنشاء: $folder');
    } else {
      print('ℹ️ المجلد موجود مسبقاً: $folder');
    }
  }

  print('--- اكتمل الإعداد بنجاح ---');
}
