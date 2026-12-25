import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

const _nearPages = 20;

FasilSlot? suggestMarker({
  required Map<FasilSlot, Place> slots,
  required AyahIdentifier at,
  required int page,
}) {
  final movable = slots.values.where((p) => p.ayah != at).toList()
    ..sort((a, b) => a.ayah.compareTo(b.ayah));
  final before = movable.where((p) => p.ayah.compareTo(at) < 0).lastOrNull;
  if (before != null && page - before.page <= _nearPages) return before.slot;
  final free = FasilSlot.values.where((s) => !slots.containsKey(s)).firstOrNull;
  if (free != null) return free;
  if (before != null || movable.isEmpty) return before?.slot;
  return movable
      .reduce((a, b) => b.updatedAt.isAfter(a.updatedAt) ? b : a)
      .slot;
}
