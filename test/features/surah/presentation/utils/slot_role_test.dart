import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/presentation/utils/slot_role.dart';

const ayah = AyahIdentifier(surah: 18, ayah: 10);

void main() {
  SlotRole role({
    bool notice = false,
    AyahIdentifier? selected,
    AyahIdentifier? playing,
    int? playingPage,
    bool following = true,
    int? jumpFrom,
    bool byJump = false,
    int? streamed,
    bool hintSeen = true,
    bool controls = false,
    bool picking = false,
  }) => slotRole(
    picking: picking,
    notice: notice,
    selected: selected,
    playing: playing,
    playingPage: playingPage,
    following: following,
    jumpFrom: jumpFrom,
    selectedByJump: byJump,
    streamedSurah: streamed,
    hintSeen: hintSeen,
    controls: controls,
  );

  test('rests with nothing to say and shows the controls when asked', () {
    expect(role(), const RestRole());
    expect(role().raised, isFalse);
    expect(role(controls: true), const ControlsRole());
    expect(role(controls: true).raised, isTrue);
  });

  test('a message stands over everything else', () {
    expect(
      role(notice: true, selected: ayah, playing: ayah, jumpFrom: 3),
      const NoticeRole(),
    );
  });

  test('a message stands over the choice of a passage', () {
    expect(role(picking: true), const PickRole());
    expect(role(picking: true, notice: true), const NoticeRole());
  });

  test('a chosen ayah comes before the recitation', () {
    expect(role(selected: ayah, playing: ayah), const AyahRole(ayah));
  });

  test('a chosen surah title offers its own actions', () {
    expect(
      role(selected: const AyahIdentifier(surah: 18, ayah: 0)),
      const SurahStartRole(18),
    );
  });

  test('a recitation keeps the slot until a tap asks for the controls', () {
    expect(role(playing: ayah, playingPage: 294), const ListenRole());
    expect(
      role(playing: ayah, playingPage: 294, controls: true),
      const ControlsRole(),
    );
  });

  test('a recitation on another page offers the way to it', () {
    expect(
      role(playing: ayah, playingPage: 294, following: false, jumpFrom: 12),
      const AwayRole(ayah: ayah, page: 294, jumpFrom: 12),
    );
  });

  test('a tap shows the controls there too', () {
    expect(
      role(playing: ayah, playingPage: 294, following: false, controls: true),
      const ControlsRole(),
    );
  });

  test('the way back stands before the ayah the jump chose', () {
    expect(
      role(selected: ayah, byJump: true, jumpFrom: 12),
      const ReturnRole(12),
    );
    expect(role(selected: ayah, jumpFrom: 12), const AyahRole(ayah));
    expect(role(selected: ayah, byJump: true), const AyahRole(ayah));
  });

  test('a jump keeps its way back over the hints and the controls', () {
    expect(
      role(jumpFrom: 12, streamed: 18, hintSeen: false, controls: true),
      const ReturnRole(12),
    );
  });

  test('the download offer comes before the first hint', () {
    expect(role(streamed: 18, hintSeen: false), const DownloadHintRole(18));
    expect(role(hintSeen: false, controls: true), const HintRole());
  });
}
