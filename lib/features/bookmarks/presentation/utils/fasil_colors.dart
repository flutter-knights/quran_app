import 'dart:ui';

import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';

extension FasilSlotColors on FasilSlot {
  Color color(FurqanColors c) => switch (this) {
    FasilSlot.wird => c.wird,
    FasilSlot.hifz => c.hifz,
    FasilSlot.muraja => c.muraja,
  };

  Color onColor(FurqanColors c) => switch (this) {
    FasilSlot.wird => c.onWird,
    FasilSlot.hifz => c.onHifz,
    FasilSlot.muraja => c.onMuraja,
  };
}
