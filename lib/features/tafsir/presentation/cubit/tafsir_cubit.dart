import 'dart:async';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failure.dart';
import '../../../quran_playback/domain/entities/ayah_identifier.dart';
import '../../../quran_playback/domain/services/quran_page_service.dart';
import '../../domain/entities/tafsir.dart';
import '../../domain/usecases/get_ayah_tafsir.dart';

part 'tafsir_state.dart';

class TafsirCubit extends Cubit<TafsirState> {
  TafsirCubit({
    required GetAyahTafsir getAyahTafsir,
    required QuranPageService pageService,
    this.retryEvery = const Duration(seconds: 10),
  }) : _getAyahTafsir = getAyahTafsir,
       _pageService = pageService,
       super(const TafsirIdle());

  final GetAyahTafsir _getAyahTafsir;
  final QuranPageService _pageService;
  final Duration retryEvery;
  Timer? _again;
  var _request = 0;
  CancelToken? _token;
  int? _page;

  Future<void> load(AyahIdentifier ayah) async {
    if (ayah.ayah == 0) {
      cancel();
      return;
    }
    switch (state) {
      case TafsirLoading(ayah: final here) || TafsirLoaded(ayah: final here)
          when here == ayah:
        return;
      default:
    }
    emit(TafsirLoading(ayah));
    await _fetch(ayah);
  }

  Future<void> _fetch(AyahIdentifier ayah) async {
    _again?.cancel();
    final request = ++_request;
    final page = _pageService.getPageForAyah(ayah.surah, ayah.ayah);
    if (_page != page) {
      _token?.cancel();
      _page = page;
      _token = CancelToken();
    }
    final result = await _getAyahTafsir(
      surah: ayah.surah,
      ayah: ayah.ayah,
      page: page,
      cancelToken: _token!,
    );
    if (isClosed || request != _request) return;
    result.fold((failure) {
      final offline = failure is NetworkFailure;
      emit(TafsirFailed(ayah, offline: offline));
      if (offline) _again = Timer(retryEvery, () => _fetch(ayah));
    }, (tafsir) => emit(TafsirLoaded(ayah, tafsir)));
  }

  Future<void> retry() async {
    final current = state;
    if (current is TafsirFailed) await load(current.ayah);
  }

  void cancel() {
    _dropToken();
    _request++;
    if (isClosed) return;
    if (state case TafsirLoading() || TafsirFailed()) {
      emit(const TafsirIdle());
    }
  }

  @override
  Future<void> close() {
    _dropToken();
    return super.close();
  }

  void _dropToken() {
    _again?.cancel();
    _token?.cancel();
    _token = null;
    _page = null;
  }
}
