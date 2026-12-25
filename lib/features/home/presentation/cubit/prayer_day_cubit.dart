import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/domain/usecases/load_prayer_day.dart';

part 'prayer_day_state.dart';

class PrayerDayCubit extends Cubit<PrayerDayState> {
  PrayerDayCubit({
    required LoadPrayerDay loadPrayerDay,
    DateTime Function()? now,
  }) : _loadPrayerDay = loadPrayerDay,
       _now = now ?? DateTime.now,
       super(const PrayerDayState());

  static const _countsSeconds = Duration(minutes: 10);

  final LoadPrayerDay _loadPrayerDay;
  final DateTime Function() _now;

  LoadPrayerDayParams? _params;
  StreamSubscription? _sub;
  Timer? _timer;

  Future<void> load({
    required Location location,
    required CalculationMethod method,
    required AsrSchool school,
  }) => _load(
    LoadPrayerDayParams(location: location, method: method, school: school),
  );

  Future<void> reload() async {
    final params = _params;
    if (params != null) await _load(params);
  }

  Future<void> _load(LoadPrayerDayParams params) async {
    if (isClosed) return;
    _params = params;
    final previous = _sub;
    emit(PrayerDayState(day: state.day, moment: state.moment, loading: true));
    _sub = _loadPrayerDay(params).listen(
      (result) => result.fold(
        (failure) => _show(null, failure: failure),
        (day) => _show(day, loading: day.isStale && day.failure == null),
      ),
      onError: (Object error) =>
          _show(state.day, failure: Failure.fromException(error)),
    );
    await previous?.cancel();
  }

  void _show(PrayerDay? day, {Failure? failure, bool loading = false}) {
    if (isClosed) return;
    emit(
      PrayerDayState(
        day: day,
        moment: _momentOf(day),
        failure: failure,
        loading: loading,
      ),
    );
    _schedule();
  }

  PrayerMoment? _momentOf(PrayerDay? day) => day == null
      ? null
      : PrayerMoment.at(
          _now(),
          day.today.timings,
          tomorrow: day.tomorrow?.timings,
        );

  void _schedule() {
    _timer?.cancel();
    final moment = state.moment;
    if (moment == null) return;
    final now = _now();
    final inSeconds = moment.untilChange <= _countsSeconds;
    final wait = inSeconds
        ? Duration(milliseconds: 1000 - now.millisecond)
        : Duration(seconds: 60 - now.second, milliseconds: -now.millisecond);
    _timer = Timer(wait, tick);
  }

  void tick() {
    if (isClosed) return;
    final moment = state.moment;
    if (moment == null) return;
    if (_now().day != moment.now.day) {
      _timer?.cancel();
      reload();
      return;
    }
    _show(state.day, failure: state.failure, loading: state.loading);
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _sub?.cancel();
    return super.close();
  }
}
