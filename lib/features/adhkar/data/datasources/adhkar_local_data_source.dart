import 'package:flutter/services.dart';

import '../../../../core/constants/assets_dir.dart';

abstract class AdhkarLocalDataSource {
  Future<String> readAdhkar();
}

class AdhkarLocalDataSourceImpl implements AdhkarLocalDataSource {
  @override
  Future<String> readAdhkar() =>
      rootBundle.loadString(AssetsDir.jsonDir('adhkar.json'), cache: false);
}
