import 'dart:io';

import 'package:flutter/services.dart';

/// The app uses each phone's own font, which tests do not have. The Roboto
/// that ships with Flutter stands in for it.
FontLoader latinFont() {
  final loader = FontLoader('Roboto');
  for (final weight in ['regular', 'medium', 'bold']) {
    loader.addFont(Future.value(_read('roboto-$weight.ttf')));
  }
  return loader;
}

// Read synchronously: real file futures never finish inside testWidgets.
ByteData _read(String name) {
  var folder = File(Platform.resolvedExecutable).parent;
  while (folder.path != folder.parent.path) {
    final fonts = Directory('${folder.path}/material_fonts');
    if (fonts.existsSync()) {
      final file = fonts.listSync().whereType<File>().firstWhere(
          (file) => file.uri.pathSegments.last.toLowerCase() == name);
      return ByteData.sublistView(file.readAsBytesSync());
    }
    folder = folder.parent;
  }
  throw StateError('Flutter material_fonts not found');
}
