import 'package:flutter/widgets.dart';
import 'package:quran_app/config/theme/theme_context.dart';

class LegacyPalette {
  const LegacyPalette(this._colors);

  final FurqanColors _colors;

  Color get primaryInk => _colors.ink;
  Color get qiblaGold => _colors.now;
  Color get qiblaAligned => _colors.ink;
  Color get qiblaAlignedTint => _colors.wash;
}

extension PaletteContext on BuildContext {
  LegacyPalette get palette => LegacyPalette(furqan);
}
