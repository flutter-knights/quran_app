import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../notifications/domain/usecases/get_cached_prayer_days.dart';
import '../../domain/entities/adhkar_moment.dart';

class AdhkarMomentCubit extends Cubit<AdhkarMoment?> {
  AdhkarMomentCubit(
    this._getCachedPrayerDays, {
    DateTime Function() clock = DateTime.now,
  }) : _clock = clock,
       super(null);

  final GetCachedPrayerDays _getCachedPrayerDays;
  final DateTime Function() _clock;

  Future<void> refresh() async {
    final now = _clock();
    final days = await _getCachedPrayerDays(
      GetCachedPrayerDaysParams(now: now, maxDays: 1),
    );
    if (isClosed) return;
    emit(days.isEmpty ? null : AdhkarMoment.at(now, days.first.timings));
  }
}
