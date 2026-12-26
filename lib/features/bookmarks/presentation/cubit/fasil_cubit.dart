import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../quran_playback/domain/entities/ayah_identifier.dart';
import '../../../quran_playback/domain/services/quran_page_service.dart';
import '../../domain/entities/fasil_slot.dart';
import '../../domain/entities/place.dart';
import '../../domain/usecases/get_places.dart';
import '../../domain/usecases/remove_place.dart';
import '../../domain/usecases/save_place.dart';
import 'fasil_state.dart';

class FasilCubit extends Cubit<FasilState> {
  FasilCubit({
    required this.getPlaces,
    required this.savePlace,
    required this.removePlace,
    required this.pageService,
    this.now = DateTime.now,
  }) : super(const FasilState()) {
    _load();
  }

  final GetPlaces getPlaces;
  final SavePlace savePlace;
  final RemovePlace removePlace;
  final QuranPageService pageService;
  final DateTime Function() now;

  Future<void> _load() async {
    final result = await getPlaces();
    if (isClosed) return;
    result.fold(
      (failure) =>
          emit(state.copyWith(loadFailed: true, error: failure.message)),
      (places) {
        final latest = <FasilSlot, Place>{};
        for (final place in places) {
          final slot = place.slot;
          if (slot == null) continue;
          final current = latest[slot];
          if (current == null || place.updatedAt.isAfter(current.updatedAt)) {
            latest[slot] = place;
          }
        }
        emit(
          FasilState(
            loaded: true,
            slots: {
              for (final e in latest.entries)
                if (e.value.placed) e.key: e.value,
            },
            idle: {
              for (final e in latest.entries)
                if (!e.value.placed) e.key: e.value,
            },
          ),
        );
      },
    );
  }

  Future<void> reload() async {
    if (!state.loadFailed) return;
    emit(const FasilState());
    await _load();
  }

  Future<({Place? previous, Place moved})?> move(
    FasilSlot slot,
    AyahIdentifier ayah,
  ) async {
    if (!state.loaded || ayah.ayah == 0) return null;
    final previous = state.slots[slot];
    final page = pageService.getPageForAyah(ayah.surah, ayah.ayah);
    final when = now();
    final moved = Place(
      id:
          (previous ?? state.idle[slot])?.id ??
          '${when.microsecondsSinceEpoch}',
      ayah: ayah,
      page: page,
      slot: slot,
      name: state.nameOf(slot),
      createdAt: previous?.createdAt ?? when,
      updatedAt: when,
      migrated: previous?.migrated ?? false,
    );
    if (!await _write(slot, moved)) return null;
    return (previous: previous, moved: moved);
  }

  Future<Place?> clear(FasilSlot slot) async {
    final place = state.slots[slot];
    if (!state.loaded || place == null) return null;
    final name = place.name;
    final done = name == null
        ? await _remove(slot, place)
        : await _write(slot, _named(place.id, slot, name));
    return done ? place : null;
  }

  Future<bool> restore(FasilSlot slot, Place? previous) async {
    if (!state.loaded) return false;
    if (previous != null) return _write(slot, previous);
    return state.slots[slot] == null || await clear(slot) != null;
  }

  Future<bool> rename(FasilSlot slot, String name) async {
    if (!state.loaded) return false;
    final trimmed = name.trim();
    if (trimmed == (state.nameOf(slot) ?? '')) return true;
    final place = state.slots[slot];
    if (place != null) {
      return _write(
        slot,
        trimmed.isEmpty
            ? place.copyWith(clearName: true)
            : place.copyWith(name: trimmed),
      );
    }
    final idle = state.idle[slot];
    if (trimmed.isNotEmpty) {
      return _write(slot, _named(idle?.id, slot, trimmed));
    }
    return idle == null || await _remove(slot, idle);
  }

  static Map<FasilSlot, Place> _with(
    Map<FasilSlot, Place> from,
    FasilSlot slot,
    Place? place,
  ) => {
    for (final e in from.entries)
      if (e.key != slot) e.key: e.value,
    slot: ?place,
  };

  Place _named(String? id, FasilSlot slot, String name) {
    final when = now();
    return Place(
      id: id ?? '${when.microsecondsSinceEpoch}',
      ayah: Place.nowhere,
      page: 0,
      slot: slot,
      name: name,
      createdAt: when,
      updatedAt: when,
    );
  }

  Future<bool> _remove(FasilSlot slot, Place place) async {
    final result = await removePlace(place.id);
    if (isClosed) return false;
    return result.fold(
      (failure) {
        emit(state.copyWith(error: failure.message));
        return false;
      },
      (_) {
        emit(
          state.copyWith(
            slots: _with(state.slots, slot, null),
            idle: _with(state.idle, slot, null),
            clearError: true,
          ),
        );
        return true;
      },
    );
  }

  Future<bool> _write(FasilSlot slot, Place place) async {
    final result = await savePlace(place);
    if (isClosed) return false;
    return result.fold(
      (failure) {
        emit(state.copyWith(error: failure.message));
        return false;
      },
      (_) {
        emit(
          state.copyWith(
            slots: _with(state.slots, slot, place.placed ? place : null),
            idle: _with(state.idle, slot, place.placed ? null : place),
            clearError: true,
          ),
        );
        return true;
      },
    );
  }
}
