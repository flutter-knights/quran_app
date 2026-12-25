import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import '../../../domain/entities/surah_entity.dart';
import '../../../domain/usecases/get_surah_list.dart';

class SurahListState extends Equatable {
  const SurahListState({this.surahs = const [], this.failed = false});

  final List<SurahEntity> surahs;
  final bool failed;

  bool get loading => surahs.isEmpty && !failed;

  @override
  List<Object?> get props => [surahs, failed];
}

class SurahCubit extends Cubit<SurahListState> {
  final GetSurahList getSurahList;

  SurahCubit(this.getSurahList) : super(const SurahListState());

  Future<void> fetchSurahs() async {
    emit(const SurahListState());
    try {
      final surahs = await getSurahList.call(NoParams());
      if (isClosed) return;
      emit(SurahListState(surahs: surahs, failed: surahs.isEmpty));
    } catch (_) {
      if (!isClosed) emit(const SurahListState(failed: true));
    }
  }
}
