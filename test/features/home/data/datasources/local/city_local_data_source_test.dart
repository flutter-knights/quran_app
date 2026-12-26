import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/home/data/datasources/local/city_local_data_source.dart';
import 'package:quran_app/features/home/data/repositories/city_repository_impl.dart';

class _Flaky extends CachingAssetBundle {
  _Flaky(this.failures);

  int failures;
  int reads = 0;

  @override
  Future<ByteData> load(String key) {
    reads++;
    return failures-- > 0
        ? Future.error(StateError('unreadable'))
        : rootBundle.load(key);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the bundled asset is read once', () async {
    final bundle = _Flaky(0);
    final source = CityLocalDataSource(bundle: bundle);
    final first = await source.load();
    expect(first, isNotEmpty);
    expect(await source.load(), same(first));
    expect(bundle.reads, 1);
  });

  test('a failed read is a Failure, and the next try reads again', () async {
    final repository = CityRepositoryImpl(
      local: CityLocalDataSource(bundle: _Flaky(1)),
    );
    expect((await repository.countries()).isLeft(), isTrue);
    expect((await repository.countries()).isRight(), isTrue);
  });
}
