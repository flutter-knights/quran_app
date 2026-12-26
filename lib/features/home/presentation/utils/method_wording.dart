import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/utils/calculation_method_for_country.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/notifications/presentation/utils/calculation_method_localization.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

String methodName(BuildContext context, {bool markAutomatic = false}) {
  final chosen = context.select(
    (SettingsCubit c) => c.state.settingsModel.calculationMethod,
  );
  final country = context.select((LocationCubit c) => c.state.saved?.enCountry);
  if (chosen != CalculationMethod.auto) return chosen.localized(context);
  final name = calculationMethodForCountry(country).localized(context);
  return markAutomatic ? PendingS.of(context).place_methodAuto(name) : name;
}
