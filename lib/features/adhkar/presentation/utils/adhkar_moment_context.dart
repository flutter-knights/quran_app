import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../home/presentation/cubit/prayer_day_cubit.dart';
import '../../domain/entities/adhkar_moment.dart';

extension AdhkarMomentContext on BuildContext {
  AdhkarMoment? selectAdhkarMoment() => select(_momentOf);

  AdhkarMoment? readAdhkarMoment() => _momentOf(read<PrayerDayCubit>());

  static AdhkarMoment? _momentOf(PrayerDayCubit cubit) =>
      switch (cubit.state.moment) {
        final moment? => AdhkarMoment.of(moment),
        null => null,
      };
}
