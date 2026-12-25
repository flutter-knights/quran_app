import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/feedback/app_snack.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/fasil_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/saved_ayat_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/enum_localization.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_labels.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

typedef PlaceVoice = ({
  void Function(String message, VoidCallback undo) done,
  void Function(VoidCallback retry) failed,
});

PlaceVoice snackVoice(BuildContext context) {
  final messenger = ScaffoldMessenger.of(context);
  final s = PendingS.of(context);
  return (
    done: (message, undo) => showSnackOn(
      messenger,
      message,
      actionLabel: s.common_undo,
      onAction: undo,
    ),
    failed: (retry) => showSnackOn(
      messenger,
      s.places_notSaved,
      actionLabel: s.common_retry,
      onAction: retry,
    ),
  );
}

(String, String) _ayahWords(BuildContext context, AyahIdentifier ayah) =>
    (ayah.ayah.toLocalized(context), surahDisplayName(context, ayah.surah));

Future<void> putMarker(
  BuildContext context,
  FasilSlot slot,
  AyahIdentifier ayah,
  PlaceVoice voice,
) {
  final cubit = context.read<FasilCubit>();
  final s = PendingS.of(context);
  final name = markerName(context, cubit.state, slot);
  final (number, surah) = _ayahWords(context, ayah);
  Future<void> write() async {
    final result = await cubit.move(slot, ayah);
    if (result == null) return voice.failed(write);
    final previous = result.previous;
    voice.done(
      previous == null
          ? s.reader_placed(name, number, surah)
          : s.reader_moved(name, number, surah),
      () => cubit.restore(slot, previous),
    );
  }

  return write();
}

Future<void> clearMarker(
  BuildContext context,
  FasilSlot slot,
  PlaceVoice voice,
) async {
  final cubit = context.read<FasilCubit>();
  final place = cubit.state.slots[slot];
  if (place == null) return;
  final (number, surah) = _ayahWords(context, place.ayah);
  final message = PendingS.of(
    context,
  ).reader_unplaced(markerName(context, cubit.state, slot), number, surah);
  Future<void> write() async {
    await cubit.clear(slot) == null
        ? voice.failed(write)
        : voice.done(message, () => cubit.restore(slot, place));
  }

  return write();
}

Future<void> removeSaved(
  BuildContext context,
  Place place,
  PlaceVoice voice,
) async {
  final cubit = context.read<SavedAyatCubit>();
  final (number, surah) = _ayahWords(context, place.ayah);
  final message = PendingS.of(context).reader_unsaved(number, surah);
  Future<void> write() async {
    await cubit.remove(place);
    cubit.state.contains(place.ayah)
        ? voice.failed(write)
        : voice.done(message, () => cubit.restore(place));
  }

  return write();
}

Future<void> toggleSaved(
  BuildContext context,
  AyahIdentifier ayah,
  PlaceVoice voice,
) async {
  final cubit = context.read<SavedAyatCubit>();
  if (cubit.state.find(ayah) case final place?) {
    return removeSaved(context, place, voice);
  }
  final (number, surah) = _ayahWords(context, ayah);
  final message = PendingS.of(context).reader_saved(number, surah);
  Future<void> write() async {
    final place = await cubit.save(ayah);
    place == null
        ? voice.failed(write)
        : voice.done(message, () => cubit.remove(place));
  }

  return write();
}

Future<void> renameMarker(
  BuildContext context,
  FasilSlot slot,
  String name,
  PlaceVoice voice,
) async {
  final cubit = context.read<FasilCubit>();
  final wanted = name.trim() == slot.localized(context) ? '' : name;
  Future<void> write() async {
    if (!await cubit.rename(slot, wanted)) voice.failed(write);
  }

  return write();
}
