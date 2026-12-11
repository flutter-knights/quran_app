import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/helper%20functions/basmala_helpers.dart';

void main() {
  test('every surah except 1 and 9 has a basmala', () {
    expect(surahHasBasmala(1), isFalse);
    expect(surahHasBasmala(9), isFalse);
    expect(surahHasBasmala(2), isTrue);
    expect(surahHasBasmala(114), isTrue);
  });
}
