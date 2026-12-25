import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/surah/presentation/cubit/mushaf/mushaf_state.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';

void main() {
  test('focus on 2:255 opens page 42 as a jump with the surah opened', () {
    final args = MushafArgs.focus(const AyahIdentifier(surah: 2, ayah: 255));
    expect(args.page, 42);
    expect(args.focusAyah, const AyahIdentifier(surah: 2, ayah: 255));
    expect(args.openedSurah, 2);
    expect(args.origin, MushafOrigin.jump);
  });

  test('focus on a banner (4:0) resolves page 77, not the phantom 76', () {
    final args = MushafArgs.focus(const AyahIdentifier(surah: 4, ayah: 0));
    expect(args.page, 77);
    expect(MushafState.initial(args).selectedAyah, isNull);
  });

  test('picking opens the page where the passage starts, as a jump', () {
    const draft = RangeDraft(
      start: AyahIdentifier(surah: 2, ayah: 255),
      end: AyahIdentifier(surah: 2, ayah: 257),
    );
    final args = MushafArgs.picking(draft);
    expect((args.page, args.openedSurah), (42, 2));
    expect(args.origin, MushafOrigin.jump);
    expect(args.draft, draft);
    expect(MushafState.initial(args).selectedAyah, isNull);
  });

  test('the default origin is normal', () {
    expect(const MushafArgs(page: 3).origin, MushafOrigin.normal);
  });

  test(
    'nowPlaying on 3:4 opens page 50 as a jump with the player, not a leaf',
    () {
      final args = MushafArgs.nowPlaying(
        const AyahIdentifier(surah: 3, ayah: 4),
      );
      expect(args.page, 50);
      expect(args.openedSurah, 3);
      expect(args.origin, MushafOrigin.jump);
      expect(args.focusAyah, isNull);
      final initial = MushafState.initial(args);
      expect(initial.selectedAyah, isNull);
      expect(initial.followPlayback, isTrue);
    },
  );
}
