import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/di/dependency_injection.dart';
import 'package:quran_app/features/home/domain/repositories/location_repository.dart';
import 'package:quran_app/features/qibla/presentation/cubit/qibla_cubit.dart';
import 'package:quran_app/features/qibla/qibla_di.dart';

void main() {
  test(
    'initQibla resolves QiblaCubit with no LocationRepository registered',
    () {
      expect(sl.isRegistered<LocationRepository>(), isFalse);
      addTearDown(sl.reset);
      initQibla();
      expect(sl.isRegistered<QiblaCubit>(), isTrue);
      expect(sl<QiblaCubit>(), isA<QiblaCubit>());
    },
  );
}
