import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/domain/usecases/get_prayer_calendar.dart';
import 'package:quran_app/features/home/domain/usecases/load_prayer_month.dart';

part 'prayer_calendar_state.dart';

class PrayerCalendarCubit extends Cubit<PrayerCalendarState> {
  PrayerCalendarCubit({
    required GetPrayerCalendar getPrayerCalendar,
    required LoadPrayerMonth loadPrayerMonth,
  }) : _getPrayerCalendar = getPrayerCalendar,
       _loadPrayerMonth = loadPrayerMonth,
       super(PrayerCalendarState(days: getPrayerCalendar()));

  final GetPrayerCalendar _getPrayerCalendar;
  final LoadPrayerMonth _loadPrayerMonth;

  void refresh() => emit(PrayerCalendarState(days: _getPrayerCalendar()));

  Future<void> loadNextMonth({
    required Location location,
    required CalculationMethod method,
    required AsrSchool school,
  }) async {
    final month = state.nextMonth;
    if (month == null || state.loading) return;
    emit(PrayerCalendarState(days: state.days, loading: true));
    final result = await _loadPrayerMonth(
      LoadPrayerMonthParams(
        month: month,
        location: location,
        method: method,
        school: school,
      ),
    );
    if (isClosed) return;
    emit(
      PrayerCalendarState(
        days: _getPrayerCalendar(),
        failure: result.fold((failure) => failure, (_) => null),
      ),
    );
  }
}
