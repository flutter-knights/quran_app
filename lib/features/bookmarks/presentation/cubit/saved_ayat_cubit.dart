import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../quran_playback/domain/entities/ayah_identifier.dart';
import '../../../quran_playback/domain/services/quran_page_service.dart';
import '../../domain/entities/place.dart';
import '../../domain/usecases/get_places.dart';
import '../../domain/usecases/remove_place.dart';
import '../../domain/usecases/save_place.dart';
import 'saved_ayat_state.dart';

class SavedAyatCubit extends Cubit<SavedAyatState> {
  SavedAyatCubit({
    required this.getPlaces,
    required this.savePlace,
    required this.removePlace,
    required this.pageService,
    this.now = DateTime.now,
  }) : super(const SavedAyatState()) {
    _load();
  }

  final GetPlaces getPlaces;
  final SavePlace savePlace;
  final RemovePlace removePlace;
  final QuranPageService pageService;
  final DateTime Function() now;
  final _saving = <AyahIdentifier>{};

  static List<Place> _newestFirst(Iterable<Place> places) =>
      places.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  static Iterable<Place> _oneEach(Iterable<Place> places) {
    final byAyah = <AyahIdentifier, Place>{};
    for (final place in places) {
      final current = byAyah[place.ayah];
      if (current == null || place.createdAt.isAfter(current.createdAt)) {
        byAyah[place.ayah] = place;
      }
    }
    return byAyah.values;
  }

  Future<void> _load() async {
    final result = await getPlaces();
    if (isClosed) return;
    result.fold(
      (failure) =>
          emit(state.copyWith(loadFailed: true, error: failure.message)),
      (places) => emit(
        state.copyWith(
          loaded: true,
          items: _newestFirst(_oneEach(places.where((p) => p.slot == null))),
          clearError: true,
        ),
      ),
    );
  }

  Future<void> reload() async {
    if (!state.loadFailed) return;
    emit(const SavedAyatState());
    await _load();
  }

  Future<Place?> save(AyahIdentifier ayah) async {
    if (!state.loaded || ayah.ayah == 0 || state.contains(ayah)) return null;
    if (!_saving.add(ayah)) return null;
    final when = now();
    final place = Place(
      id: when.microsecondsSinceEpoch.toString(),
      ayah: ayah,
      page: pageService.getPageForAyah(ayah.surah, ayah.ayah),
      createdAt: when,
      updatedAt: when,
    );
    final added = await _add(place);
    _saving.remove(ayah);
    return added ? place : null;
  }

  Future<bool> restore(Place place) async {
    if (!state.loaded) return false;
    return state.contains(place.ayah) || await _add(place);
  }

  Future<bool> remove(Place place) async {
    if (!state.loaded) return false;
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
            items: state.items.where((p) => p.id != place.id).toList(),
            clearError: true,
          ),
        );
        return true;
      },
    );
  }

  Future<bool> _add(Place place) async {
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
            items: _newestFirst([...state.items, place]),
            clearError: true,
          ),
        );
        return true;
      },
    );
  }
}
