import 'package:hive_ce/hive.dart';
import 'package:quran_app/features/ahadith/data/models/hadith_hive_model.dart';

class DailyHadithLocalDataSource {
  DailyHadithLocalDataSource({required this.box});
  final Box<HadithHiveModel> box;

  HadithHiveModel? get(String dateKey) => box.get(dateKey);

  Future<void> put(String dateKey, HadithHiveModel model) =>
      box.put(dateKey, model);
}
