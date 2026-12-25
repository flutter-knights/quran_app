import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/quran_playback/data/utils/silent_wav.dart';

void main() {
  test('a WAV of silence with the asked length', () {
    final bytes = silentWav(const Duration(milliseconds: 1500));
    expect(bytes.length, 44 + 12000);
    expect(String.fromCharCodes(bytes.take(4)), 'RIFF');
    expect(String.fromCharCodes(bytes.skip(8).take(8)), 'WAVEfmt ');
    expect(bytes.skip(44), everyElement(128));
    expect(bytes.buffer.asByteData().getUint32(40, Endian.little), 12000);
  });
}
