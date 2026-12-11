import 'package:flutter/widgets.dart';
import 'package:quran_app/features/qibla/domain/entities/compass_rose.dart';
import 'package:quran_app/generated/l10n.dart';

extension CompassRoseL10n on CompassRose {
  String localized(BuildContext context) {
    final s = S.of(context);
    switch (this) {
      case CompassRose.n:
        return s.compass_rose_n;
      case CompassRose.ne:
        return s.compass_rose_ne;
      case CompassRose.e:
        return s.compass_rose_e;
      case CompassRose.se:
        return s.compass_rose_se;
      case CompassRose.s:
        return s.compass_rose_s;
      case CompassRose.sw:
        return s.compass_rose_sw;
      case CompassRose.w:
        return s.compass_rose_w;
      case CompassRose.nw:
        return s.compass_rose_nw;
    }
  }
}
