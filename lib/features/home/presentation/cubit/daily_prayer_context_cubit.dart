import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/domain/entities/daily_prayer_context.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/usecases/get_daily_prayer_context.dart';

part 'daily_prayer_context_state.dart';

class DailyPrayerContextCubit extends Cubit<DailyPrayerContextState> {
  DailyPrayerContextCubit({required this.getDailyPrayerContext})
    : super(DailyPrayerContextInitial());

  final GetDailyPrayerContext getDailyPrayerContext;

  StreamSubscription? _sub;

  Future<void> load({
    required Location location,
    required CalculationMethod method,
    required AsrSchool school,
  }) async {
    if (isClosed) return;
    final old = _sub;
    if (state is DailyPrayerContextInitial ||
        state is DailyPrayerContextFailed) {
      emit(DailyPrayerContextLoading());
    }
    _sub =
        getDailyPrayerContext(
          GetDailyPrayerContextParams(
            location: location,
            method: method,
            school: school,
          ),
        ).listen((result) {
          if (isClosed) return;
          result.fold(
            (failure) => emit(DailyPrayerContextFailed(failure)),
            (dailyPrayerContext) =>
                emit(DailyPrayerContextLoaded(dailyPrayerContext)),
          );
        });
    await old?.cancel();
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
