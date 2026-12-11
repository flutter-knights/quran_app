import 'dart:io';

import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:path_provider/path_provider.dart';

Future<void> initHydratedCubit() async {
  final directory = await getApplicationDocumentsDirectory();
  final storageDir = HydratedStorageDirectory(directory.path);

  try {
    HydratedBloc.storage = await HydratedStorage.build(
      storageDirectory: storageDir,
    );
  } catch (_) {
    for (final name in ['hydrated_box.hive', 'hydrated_box.lock']) {
      try {
        await File('${directory.path}/$name').delete();
      } catch (_) {}
    }
    HydratedBloc.storage = await HydratedStorage.build(
      storageDirectory: storageDir,
    );
  }
}
