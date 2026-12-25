import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/check_hadith_source.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_local_hadith_texts.dart';
import 'package:quran_app/features/ahadith/domain/usecases/load_hadith_texts.dart';

typedef HadithId = (String bookSlug, String number);

class HadithWordingState extends Equatable {
  const HadithWordingState({
    this.texts = const {},
    this.missing = const {},
    this.failure,
  });

  final Map<HadithId, Hadith> texts;
  final Set<HadithId> missing;
  final Failure? failure;

  @override
  List<Object?> get props => [texts, missing, failure];
}

class HadithWordingCubit extends Cubit<HadithWordingState> {
  HadithWordingCubit(this._load, this._local, this._source)
    : super(const HadithWordingState());

  final LoadHadithTexts _load;
  final GetLocalHadithTexts _local;
  final CheckHadithSource _source;
  final _asked = <HadithId, HadithEntry>{};

  void want(String bookSlug, HadithEntry entry) {
    final id = (bookSlug, entry.number);
    if (_asked.containsKey(id)) return;
    _asked[id] = entry;
    final local = _local(bookSlug, [entry.number])[entry.number];
    local == null ? _fetch(id, entry) : _show({id: local});
  }

  Future<void> check() async {
    final reachable = await _source();
    if (isClosed) return;
    if (!reachable) return _fail(const NetworkFailure(''), const {});
    if (state.missing.isNotEmpty) return retry();
    emit(HadithWordingState(texts: state.texts));
  }

  Future<void> retry() async {
    if (state.missing.isEmpty) return check();
    await _askAgain(state.texts);
  }

  Future<void> _askAgain(Map<HadithId, Hadith> texts) async {
    final waiting = state.missing;
    emit(HadithWordingState(texts: texts));
    await Future.wait([for (final id in waiting) _fetch(id, _asked[id]!)]);
  }

  Future<void> _fetch(HadithId id, HadithEntry entry) async {
    final loaded = await _load(id.$1, [entry]);
    if (isClosed) return;
    await loaded.fold((failure) async => _fail(failure, {id}), (texts) async {
      final text = texts[entry.number];
      if (text == null) return _fail(null, {id});
      if (state.failure is! NetworkFailure) return _show({id: text});
      await _askAgain({...state.texts, id: text});
    });
  }

  void _show(Map<HadithId, Hadith> texts) => emit(
    HadithWordingState(
      texts: {...state.texts, ...texts},
      missing: state.missing,
      failure: state.failure,
    ),
  );

  void _fail(Failure? failure, Set<HadithId> missing) => emit(
    HadithWordingState(
      texts: state.texts,
      missing: {...state.missing, ...missing},
      failure: failure ?? state.failure,
    ),
  );
}
