import 'dart:typed_data';

const _dropped = 0;
const _space = 0x20;
const _alef = 0x627;
const _heh = 0x647;
const _yeh = 0x64A;

String hadithSearchKey(String text) {
  final key = Uint16List(text.length);
  var length = 0;
  for (var i = 0; i < text.length; i++) {
    final letter = _fold(text.codeUnitAt(i));
    if (letter == _dropped) continue;
    if (letter == _space && (length == 0 || key[length - 1] == _space)) {
      continue;
    }
    key[length++] = letter;
  }
  if (length > 0 && key[length - 1] == _space) length--;
  return String.fromCharCodes(key, 0, length);
}

int _fold(int unit) => switch (unit) {
  0x640 || 0x670 => _dropped,
  0x622 || 0x623 || 0x625 || 0x671 => _alef,
  0x629 => _heh,
  0x649 => _yeh,
  >= 0x620 && <= 0x64A => unit,
  0x27 || 0x60 || 0x2018 || 0x2019 => _dropped,
  0x2BC || 0x2BE || 0x2BF => _dropped,
  >= 0x610 && <= 0x61A => _dropped,
  >= 0x64B && <= 0x65F || >= 0x6D6 && <= 0x6ED => _dropped,
  >= 0x30 && <= 0x39 || >= 0x61 && <= 0x7A => unit,
  >= 0x41 && <= 0x5A => unit + 0x20,
  < 0xC0 || 0xD7 || 0xF7 => _space,
  < 0x600 || >= 0x1E00 && < 0x2000 => String.fromCharCode(
    unit,
  ).toLowerCase().codeUnitAt(0),
  < 0x620 || >= 0x66A && <= 0x66D || 0x6D4 => _space,
  >= 0x2000 && < 0x3040 || >= 0xD800 && < 0xF900 => _space,
  0xFD3E || 0xFD3F || >= 0xFEFF => _space,
  _ => unit,
};
