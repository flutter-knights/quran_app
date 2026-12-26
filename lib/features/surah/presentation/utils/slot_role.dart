import 'package:equatable/equatable.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

sealed class SlotRole extends Equatable {
  const SlotRole();

  bool get raised => true;

  @override
  List<Object?> get props => [];
}

final class RestRole extends SlotRole {
  const RestRole();

  @override
  bool get raised => false;
}

final class NoticeRole extends SlotRole {
  const NoticeRole();
}

final class ControlsRole extends SlotRole {
  const ControlsRole();
}

final class HintRole extends SlotRole {
  const HintRole();
}

final class SurahStartRole extends SlotRole {
  const SurahStartRole(this.surah);

  final int surah;

  @override
  List<Object?> get props => [surah];
}

final class AyahRole extends SlotRole {
  const AyahRole(this.ayah);

  final AyahIdentifier ayah;

  @override
  List<Object?> get props => [ayah];
}

final class ListenRole extends SlotRole {
  const ListenRole();
}

final class AwayRole extends SlotRole {
  const AwayRole({required this.ayah, required this.page, this.jumpFrom});

  final AyahIdentifier ayah;
  final int page;
  final int? jumpFrom;

  @override
  List<Object?> get props => [ayah, page, jumpFrom];
}

final class ReturnRole extends SlotRole {
  const ReturnRole(this.page);

  final int page;

  @override
  List<Object?> get props => [page];
}

final class PickRole extends SlotRole {
  const PickRole();
}

final class DownloadHintRole extends SlotRole {
  const DownloadHintRole(this.surah);

  final int surah;

  @override
  List<Object?> get props => [surah];
}

SlotRole slotRole({
  bool picking = false,
  bool notice = false,
  AyahIdentifier? selected,
  AyahIdentifier? playing,
  int? playingPage,
  bool following = true,
  int? jumpFrom,
  bool selectedByJump = false,
  int? streamedSurah,
  required bool hintSeen,
  required bool controls,
}) {
  if (notice) return const NoticeRole();
  if (picking) return const PickRole();
  if (selected != null) {
    if (selectedByJump && jumpFrom != null) return ReturnRole(jumpFrom);
    return selected.ayah == 0
        ? SurahStartRole(selected.surah)
        : AyahRole(selected);
  }
  if (playing != null) {
    if (controls) return const ControlsRole();
    return following || playingPage == null
        ? const ListenRole()
        : AwayRole(ayah: playing, page: playingPage, jumpFrom: jumpFrom);
  }
  if (jumpFrom != null) return ReturnRole(jumpFrom);
  if (streamedSurah != null) return DownloadHintRole(streamedSurah);
  if (!hintSeen) return const HintRole();
  return controls ? const ControlsRole() : const RestRole();
}
