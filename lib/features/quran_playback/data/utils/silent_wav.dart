import 'dart:typed_data';

const _sampleRate = 8000;
const _headerLength = 44;

Uint8List silentWav(Duration length) {
  final samples = _sampleRate * length.inMilliseconds ~/ 1000;
  final bytes = Uint8List(_headerLength + samples)
    ..fillRange(_headerLength, _headerLength + samples, 128);
  final header = ByteData.sublistView(bytes, 0, _headerLength);
  void tag(int at, String text) => bytes.setAll(at, text.codeUnits);
  void number(int at, int value) => header.setUint32(at, value, Endian.little);
  void short(int at, int value) => header.setUint16(at, value, Endian.little);
  tag(0, 'RIFF');
  number(4, _headerLength - 8 + samples);
  tag(8, 'WAVEfmt ');
  number(16, 16);
  short(20, 1);
  short(22, 1);
  number(24, _sampleRate);
  number(28, _sampleRate);
  short(32, 1);
  short(34, 8);
  tag(36, 'data');
  number(40, samples);
  return bytes;
}
