import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

bool locationReloadNeeded(Location? previous, Location? current) {
  if (current == null) return false;
  if (previous == null) return true;
  return previous.latitude != current.latitude ||
      previous.longitude != current.longitude ||
      previous.enCountry != current.enCountry ||
      previous.name != current.name;
}

void reloadPrayerTimes(BuildContext context) {
  final saved = context.read<LocationCubit>().state.saved;
  if (saved == null) return;
  final settings = context.read<SettingsCubit>().state.settingsModel;
  context.read<PrayerDayCubit>().load(
    location: saved,
    method: settings.calculationMethod,
    school: settings.asrSchool,
  );
}
