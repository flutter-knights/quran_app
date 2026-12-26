import 'dart:io';
import 'dart:ui' show Locale;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/settings/data/models/settings_model.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

late Directory _tempDir;

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    _tempDir = Directory.systemTemp.createTempSync('settings_cubit_test_');
    HydratedBloc.storage = await HydratedStorage.build(
      storageDirectory: HydratedStorageDirectory(_tempDir.path),
    );
  });

  tearDownAll(() async {
    await HydratedBloc.storage.close();
    _tempDir.deleteSync(recursive: true);
  });

  setUp(() async {
    await HydratedBloc.storage.clear();
  });

  test('default state has speed=1.0 and reciter=alafasy', () {
    final cubit = SettingsCubit();
    expect(cubit.state.settingsModel.playbackSpeed, 1.0);
    expect(cubit.state.settingsModel.defaultReciter, Reciter.alafasy);
  });

  test('the first run on an English phone opens in English', () {
    final cubit = SettingsCubit(device: const Locale('en', 'US'));
    expect(cubit.state.settingsModel.isArabic, isFalse);
  });

  for (final language in ['ar', 'fr', 'ur']) {
    test('a phone in $language opens in Arabic', () {
      final cubit = SettingsCubit(device: Locale(language));
      expect(cubit.state.settingsModel.isArabic, isTrue);
    });
  }

  test('a stored language is kept whatever the phone speaks', () async {
    final first = SettingsCubit(device: const Locale('ar'));
    await first.close();
    final next = SettingsCubit(device: const Locale('en'));
    expect(next.state.settingsModel.isArabic, isTrue);
  });

  test('the setup step is stored, and a bad one starts from the first', () {
    final cubit = SettingsCubit()..updateSetupStep(2);
    final stored = cubit.toJson(cubit.state)!;
    expect(SettingsModel.fromMap(stored).setupStep, 2);
    expect(SettingsModel.fromMap({...stored, 'setupStep': 'x'}).setupStep, 0);
    expect(SettingsModel.fromMap({...stored, 'setupStep': 9}).setupStep, 2);
  });

  blocTest<SettingsCubit, SettingsState>(
    'updatePlaybackSpeed emits new speed',
    build: () => SettingsCubit(),
    act: (c) => c.updatePlaybackSpeed(1.5),
    expect: () => [
      isA<SettingsState>().having(
        (s) => s.settingsModel.playbackSpeed,
        'speed',
        1.5,
      ),
    ],
  );

  blocTest<SettingsCubit, SettingsState>(
    'updateDefaultReciter emits new reciter',
    build: () => SettingsCubit(),
    act: (c) => c.updateDefaultReciter(Reciter.husary),
    expect: () => [
      isA<SettingsState>().having(
        (s) => s.settingsModel.defaultReciter,
        'reciter',
        Reciter.husary,
      ),
    ],
  );

  test('toMap / fromMap round-trips new fields', () {
    final model = SettingsModel(
      isFormat12Hours: false,
      isArabic: true,
      playbackSpeed: 1.25,
      defaultReciter: Reciter.minshawyMurattal,
    );
    final round = SettingsModel.fromMap(model.toMap());
    expect(round.playbackSpeed, 1.25);
    expect(round.defaultReciter, Reciter.minshawyMurattal);
  });

  test('toMap / fromMap round-trips isPrayerStripPinned', () {
    final model = SettingsModel(
      isFormat12Hours: false,
      isArabic: true,
      playbackSpeed: 1.0,
      defaultReciter: Reciter.alafasy,
      isPrayerStripPinned: true,
    );
    final round = SettingsModel.fromMap(model.toMap());
    expect(round.isPrayerStripPinned, true);
  });

  test('fromMap defaults isPrayerStripPinned to false when missing', () {
    final round = SettingsModel.fromMap({
      'isArabic': true,
      'isFormat12Hours': true,
      'playbackSpeed': 1.0,
      'defaultReciter': 'alafasy',
    });
    expect(round.isPrayerStripPinned, false);
  });

  blocTest<SettingsCubit, SettingsState>(
    'updatePrayerStripPinned(true) emits new state with flag true',
    build: () => SettingsCubit(),
    act: (c) => c.updatePrayerStripPinned(true),
    expect: () => [
      isA<SettingsState>().having(
        (s) => s.settingsModel.isPrayerStripPinned,
        'isPrayerStripPinned',
        true,
      ),
    ],
  );

  blocTest<SettingsCubit, SettingsState>(
    'updatePrayerStripPinned(false) emits new state with flag false',
    build: () => SettingsCubit()..updatePrayerStripPinned(true),
    act: (c) => c.updatePrayerStripPinned(false),
    expect: () => [
      isA<SettingsState>().having(
        (s) => s.settingsModel.isPrayerStripPinned,
        'isPrayerStripPinned',
        false,
      ),
    ],
  );

  blocTest<SettingsCubit, SettingsState>(
    'updateCalculationMethod emits new method',
    build: () => SettingsCubit(),
    act: (c) => c.updateCalculationMethod(CalculationMethod.egypt),
    verify: (c) => expect(
      c.state.settingsModel.calculationMethod,
      CalculationMethod.egypt,
    ),
  );

  blocTest<SettingsCubit, SettingsState>(
    'updateAsrSchool emits new school',
    build: () => SettingsCubit(),
    act: (c) => c.updateAsrSchool(AsrSchool.hanafi),
    verify: (c) => expect(c.state.settingsModel.asrSchool, AsrSchool.hanafi),
  );
}
