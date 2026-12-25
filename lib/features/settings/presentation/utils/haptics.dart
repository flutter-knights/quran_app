import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

void buzz(BuildContext context, AsyncCallback pulse) {
  if (context.read<SettingsCubit>().state.settingsModel.haptics) pulse();
}
