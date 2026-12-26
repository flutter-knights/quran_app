import 'dart:io';

import 'package:flutter/services.dart';

const _families = {
  'Kufam': ['Kufam'],
  'Fustat': ['Fustat'],
  'Roboto': ['Fustat'],
  'ScheherazadeNew': ['ScheherazadeNew-Medium', 'ScheherazadeNew-SemiBold'],
};

Future<void> loadAppFonts() async {
  for (final MapEntry(key: family, value: files) in _families.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}
