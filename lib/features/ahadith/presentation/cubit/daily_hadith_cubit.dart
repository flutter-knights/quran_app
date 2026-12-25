import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/usecases/daily_hadith_selector.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_daily_hadith.dart';

part 'daily_hadith_state.dart';

class DailyHadithCubit extends Cubit<DailyHadithState> {
  DailyHadithCubit({required this.getDailyHadith, this.now = DateTime.now})
    : super(const DailyHadithLoading());

  final GetDailyHadith getDailyHadith;
  final DateTime Function() now;

  String? _day;

  Future<void> load() async {
    final date = now();
    final day = DailyHadithSelector.dateKey(date);
    if (day == _day && state is! DailyHadithUnavailable) return;
    _day = day;
    if (state is DailyHadithLoaded) emit(const DailyHadithLoading());
    final result = await getDailyHadith(date);
    if (isClosed || day != _day) return;
    result.fold(
      (_) => emit(const DailyHadithUnavailable()),
      (data) =>
          emit(DailyHadithLoaded(hadith: data.hadith, bookSlug: data.bookSlug)),
    );
  }
}
