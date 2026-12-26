import 'dart:io';

import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/features/home/data/datasources/local/city_local_data_source.dart';
import 'package:quran_app/features/home/domain/entities/city_country.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/repositories/city_repository.dart';
import 'package:quran_app/features/home/domain/usecases/search_cities.dart';
import 'package:quran_app/features/home/presentation/cubit/city_list_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/pages/city/city_page.dart';

import '../../../../notifications/presentation/alerts_test_harness.dart'
    show MemStorage;
import '../../home_harness.dart';

class _Cities implements CityRepository {
  _Cities(this.result);

  Either<Failure, List<CityCountry>> result;

  @override
  Future<Either<Failure, List<CityCountry>>> countries() async => result;
}

void main() {
  final all = parseCities(File(CityLocalDataSource.asset).readAsBytesSync());
  late _Cities cities;

  setUpAll(() async {
    HydratedBloc.storage = MemStorage();
    registerHomeFallbacks();
    await loadAppFonts();
  });
  setUp(() {
    cities = _Cities(right(all));
    sl.registerFactory(
      () => CityListCubit(
        cityRepository: cities,
        searchCities: const SearchCities(),
      ),
    );
  });
  tearDown(() => sl.unregister<CityListCubit>());

  Future<HomeCubits> pump(
    WidgetTester tester, {
    HomeCubits? cubits,
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
  }) async {
    final all = cubits ?? HomeCubits();
    when(() => all.location.chooseCity(any())).thenAnswer((_) async => true);
    await tester.pumpHome(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<bool>(builder: (_) => const CityPage())),
          child: const Text('open'),
        ),
      ),
      all,
      locale: locale,
      look: look,
      textScale: textScale,
      size: const Size(360, 640),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return all;
  }

  testWidgets('starts in the country of the saved place', (tester) async {
    await pump(tester);
    expect(find.text('مصر'), findsOneWidget);
    expect(find.text('القاهرة'), findsOneWidget);
    expect(find.text('القليوبية'), findsOneWidget);
    expect(find.text('الاسكندرية'), findsNothing);
  });

  testWidgets('typing finds a city in any country, a tap saves it and leaves', (
    tester,
  ) async {
    final cubits = await pump(tester);
    await tester.enterText(find.byType(TextField), 'المدينة المنورة');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppRow, 'المدينة').first);
    await tester.pumpAndSettle();
    final chosen =
        verify(() => cubits.location.chooseCity(captureAny())).captured.single
            as Location;
    expect((chosen.enCountry, chosen.byHand), ('Saudi Arabia', true));
    expect(find.byType(CityPage), findsNothing);
  });

  testWidgets('without a connection it says that only the times wait', (
    tester,
  ) async {
    const waits = 'تظهر المواقيت عند توفّر الاتصال.';
    await pump(
      tester,
      cubits: HomeCubits(
        day: const PrayerDayState(failure: NetworkFailure('')),
      ),
    );
    expect(find.text(waits), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await pump(tester);
    expect(find.text(waits), findsNothing);
  });

  testWidgets('a name that is not there says so', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(TextField), 'ططططط');
    await tester.pumpAndSettle();
    expect(find.textContaining('لا توجد مدينة بهذا الاسم'), findsOneWidget);
  });

  testWidgets('the country opens in place and back returns to the cities', (
    tester,
  ) async {
    await pump(tester, locale: 'en');
    await tester.tap(find.text('Country'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(CityPage), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('a list that cannot be read can be tried again', (tester) async {
    cities.result = left(const CacheFailure('x'));
    await pump(tester);
    cities.result = right(all);
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });

  for (final locale in ['ar', 'en']) {
    for (final look in AppLook.values) {
      testWidgets('fits 360 at 200% ($locale, ${look.name})', (tester) async {
        await pump(tester, locale: locale, look: look, textScale: 2);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('a retried list opens in the country of the saved place', (
    tester,
  ) async {
    cities.result = left(const UnknownFailure('x'));
    await pump(tester);
    cities.result = right(all);
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('مصر'), findsOneWidget);
  });

  testWidgets('English notes use an English comma', (tester) async {
    await pump(tester, locale: 'en');
    await tester.enterText(find.byType(TextField), 'springfield');
    await tester.pumpAndSettle();
    expect(find.textContaining(', United States'), findsWidgets);
    expect(find.textContaining('،'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('،')), findsNothing);
  });
}
