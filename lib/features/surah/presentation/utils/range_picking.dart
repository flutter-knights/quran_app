import 'package:flutter/foundation.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';

typedef RangePick = ({RangeDraft draft, bool outside});

class RangePicking extends ValueNotifier<RangePick?> {
  RangePicking() : super(null);

  void begin(RangeDraft draft) => value = (draft: draft, outside: false);

  void touch(AyahIdentifier ayah) => _move(ayah, (draft) => draft.touch(ayah));

  void moveStart(AyahIdentifier ayah) =>
      _move(ayah, (draft) => draft.withStart(ayah.realAyah));

  void moveEnd(AyahIdentifier ayah) =>
      _move(ayah, (draft) => draft.withEnd(ayah.realAyah));

  void end() => value = null;

  void _move(AyahIdentifier ayah, RangeDraft Function(RangeDraft) move) {
    final draft = value?.draft;
    if (draft == null) return;
    final real = AyahIdentifier(surah: ayah.surah, ayah: ayah.realAyah);
    final outside = !draft.crossesSurahs && ayah.surah != draft.start.surah;
    value = (
      draft: outside || draft.crossesSurahs ? draft.touch(real) : move(draft),
      outside: outside,
    );
  }
}
