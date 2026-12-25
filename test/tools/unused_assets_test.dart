import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every icon, licence and data asset is referenced from lib/', () {
    final source = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .map((f) => f.readAsStringSync())
        .join('\n');
    final unused = [
      for (final dir in ['assets/icons', 'assets/licenses', 'assets/data'])
        for (final file in Directory(dir).listSync().whereType<File>())
          if (!file.uri.pathSegments.last.startsWith('.') &&
              !source.contains(file.uri.pathSegments.last))
            file.path,
    ];
    expect(unused, isEmpty);
  });
}
