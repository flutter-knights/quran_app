import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/app_theme_choice.dart';
import 'package:quran_app/core/constants/leaf_tap_action.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/core/constants/mushaf_reading_mode.dart';
import 'package:quran_app/features/settings/data/models/settings_model.dart';

void main() {
  group('theme from v1.4.0', () {
    for (final (stored, theme) in [
      ('neutralLight', AppThemeChoice.light),
      ('slateLight', AppThemeChoice.light),
      ('neutralDark', AppThemeChoice.dark),
      ('slateDark', AppThemeChoice.dark),
      (null, AppThemeChoice.automatic),
      ('unknown', AppThemeChoice.automatic),
    ]) {
      test('$stored becomes ${theme.name}', () {
        final model = SettingsModel.fromMap({
          'isArabic': true,
          'isFormat12Hours': true,
          'palette': ?stored,
        });
        expect(model.theme, theme);
      });
    }

    test('every new choice survives a restart under the same key', () {
      for (final theme in AppThemeChoice.values) {
        final map = SettingsModel(
          isFormat12Hours: true,
          isArabic: false,
          theme: theme,
        ).toMap();
        expect(map['palette'], theme.name);
        expect(map.containsKey('isDarkMode'), isFalse);
        expect(SettingsModel.fromMap(map).theme, theme);
      }
    });

    test('a stale isDarkMode key is ignored', () {
      final model = SettingsModel.fromMap({
        'isArabic': true,
        'isFormat12Hours': true,
        'isDarkMode': true,
      });
      expect(model.theme, AppThemeChoice.automatic);
    });
  });

  group('paper from v1.4.0', () {
    for (final name in [
      'cream',
      'sepia',
      'green',
      'gray',
      'night',
      'slateNight',
    ]) {
      test('$name stays $name', () {
        final model = SettingsModel.fromMap({
          'isArabic': true,
          'isFormat12Hours': true,
          'mushafPaper': name,
        });
        expect(model.mushafPaper.name, name);
      });
    }

    test('no stored paper follows the theme', () {
      final model = SettingsModel.fromMap({
        'isArabic': true,
        'isFormat12Hours': true,
      });
      expect(model.mushafPaper, MushafPaper.automatic);
    });
  });

  group('round-trip', () {
    test('toMap then fromMap preserves all fields', () {
      const original = SettingsModel(
        isFormat12Hours: false,
        isArabic: true,
        theme: AppThemeChoice.sepia,
      );
      final restored = SettingsModel.fromMap(original.toMap());
      expect(restored.theme, original.theme);
      expect(restored.isFormat12Hours, original.isFormat12Hours);
      expect(restored.isArabic, original.isArabic);
    });

    test(
      'notificationHintDismissed: defaults false and round-trips via map',
      () {
        const model = SettingsModel(isFormat12Hours: false, isArabic: true);
        expect(model.notificationHintDismissed, isFalse);

        final restored = SettingsModel.fromMap(
          model.copyWith(notificationHintDismissed: true).toMap(),
        );
        expect(restored.notificationHintDismissed, isTrue);
      },
    );

    test('downloadHintSeen: defaults false and round-trips via map', () {
      const model = SettingsModel(isFormat12Hours: false, isArabic: true);
      expect(model.downloadHintSeen, isFalse);

      final restored = SettingsModel.fromMap(
        model.copyWith(downloadHintSeen: true).toMap(),
      );
      expect(restored.downloadHintSeen, isTrue);
      expect(SettingsModel.fromMap({}).downloadHintSeen, isFalse);
    });
  });

  group('SettingsModel new mushaf fields', () {
    test('defaults: brightness 1.0, page mode, automatic paper', () {
      const m = SettingsModel(isFormat12Hours: false, isArabic: true);
      expect(m.pageBrightness, 1.0);
      expect(m.readingMode, MushafReadingMode.page);
      expect(m.mushafPaper, MushafPaper.automatic);
    });

    test('toMap/fromMap round-trips the new fields', () {
      const m = SettingsModel(
        isFormat12Hours: false,
        isArabic: true,
        pageBrightness: 0.75,
        readingMode: MushafReadingMode.scroll,
        mushafPaper: MushafPaper.night,
      );
      final back = SettingsModel.fromMap(m.toMap());
      expect(back.pageBrightness, 0.75);
      expect(back.readingMode, MushafReadingMode.scroll);
      expect(back.mushafPaper, MushafPaper.night);
    });

    test(
      'fromMap clamps out-of-range brightness and defaults unknown mode',
      () {
        final m = SettingsModel.fromMap({
          'isArabic': true,
          'isFormat12Hours': false,
          'pageBrightness': 5.0, // too high
          'readingMode': 'bogus',
        });
        expect(m.pageBrightness, 1.0);
        expect(m.readingMode, MushafReadingMode.page);

        final low = SettingsModel.fromMap({
          'isArabic': true,
          'isFormat12Hours': false,
          'pageBrightness': 0.0,
        });
        expect(low.pageBrightness, 0.7);

        final old = SettingsModel.fromMap({
          'isArabic': true,
          'isFormat12Hours': false,
          'pageBrightness': 0.6,
        });
        expect(old.pageBrightness, 0.7);
      },
    );
  });

  group('reader settings', () {
    test('missing keys fall back to meaning, hint unseen, screen kept on', () {
      final m = SettingsModel.fromMap({
        'isArabic': true,
        'isFormat12Hours': false,
      });
      expect(m.tapAction, LeafTapAction.meaning);
      expect(m.hintSeen, isFalse);
      expect(m.keepScreenOn, isTrue);
    });

    test('a non-bool keepScreenOn falls back to on', () {
      final m = SettingsModel.fromMap({
        'isArabic': true,
        'isFormat12Hours': false,
        'keepScreenOn': 'yes',
      });
      expect(m.keepScreenOn, isTrue);
    });

    test('an unknown tapAction name falls back to meaning', () {
      final m = SettingsModel.fromMap({
        'isArabic': true,
        'isFormat12Hours': false,
        'tapAction': 'bogus',
      });
      expect(m.tapAction, LeafTapAction.meaning);
    });

    test('round-trips through toMap', () {
      const m = SettingsModel(
        isFormat12Hours: false,
        isArabic: true,
        tapAction: LeafTapAction.options,
        hintSeen: true,
        keepScreenOn: false,
      );
      final back = SettingsModel.fromMap(m.toMap());
      expect(back.tapAction, LeafTapAction.options);
      expect(back.hintSeen, isTrue);
      expect(back.keepScreenOn, isFalse);
      expect(m.toMap()['tapAction'], 'options');
    });
  });
}
