import 'package:equatable/equatable.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';

enum PadSlot { surah, ayah, page }

class PadState extends Equatable {
  const PadState._({
    required this.surah,
    required this.ayah,
    required this.page,
    this.slot = PadSlot.ayah,
    this.fresh = true,
  });

  PadState.at(AyahIdentifier ayah)
    : this._(
        surah: ayah.surah,
        ayah: ayah.realAyah,
        page: quran.getPageNumber(ayah.surah, ayah.realAyah),
      );

  final int surah;
  final int ayah;
  final int page;
  final PadSlot slot;
  final bool fresh;

  static const _most = 999;

  bool get ayahFits => ayah > 0 && ayah <= quran.getVerseCount(surah);
  bool get pageFits => page > 0 && page <= quran.totalPagesCount;

  AyahIdentifier? get place =>
      ayahFits && pageFits ? AyahIdentifier(surah: surah, ayah: ayah) : null;

  PadState select(PadSlot slot) =>
      PadState._(surah: surah, ayah: ayah, page: page, slot: slot);

  PadState choose(int surah) =>
      PadState.at(AyahIdentifier(surah: surah, ayah: 1));

  PadState press(int digit) {
    final typed = slot == PadSlot.page ? page : ayah;
    final next = fresh ? digit : typed * 10 + digit;
    return next > _most ? this : _type(next);
  }

  PadState delete() => _type((slot == PadSlot.page ? page : ayah) ~/ 10);

  PadState _type(int value) {
    final typed = PadState._(
      surah: surah,
      ayah: slot == PadSlot.page ? ayah : value,
      page: slot == PadSlot.page ? value : page,
      slot: slot,
      fresh: false,
    );
    if (slot == PadSlot.page) {
      if (!typed.pageFits) return typed;
      final first = RangeDraft.pageEnds(value).$1;
      return PadState._(
        surah: first.surah,
        ayah: first.ayah,
        page: value,
        slot: slot,
        fresh: false,
      );
    }
    if (!typed.ayahFits) return typed;
    return PadState._(
      surah: surah,
      ayah: value,
      page: quran.getPageNumber(surah, value),
      slot: slot,
      fresh: false,
    );
  }

  @override
  List<Object?> get props => [surah, ayah, page, slot, fresh];
}
