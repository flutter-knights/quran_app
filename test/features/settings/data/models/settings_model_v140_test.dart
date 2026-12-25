import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/app_theme_choice.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/constants/leaf_tap_action.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/core/constants/mushaf_reading_mode.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/domain/entities/strip_style.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/settings/data/models/settings_model.dart';

void main() {
  const saved = {
    'isArabic': false,
    'isFormat12Hours': true,
    'palette': 'dark',
    'mushafPaper': 'green',
    'pageBrightness': .85,
    'readingMode': 'scroll',
    'playbackSpeed': 1.25,
    'defaultReciter': 'husary',
    'isPrayerStripPinned': true,
    'prayerAlerts': {
      'fajr': {
        'enabled': true,
        'sound': 'adhan',
        'ringInSilent': true,
        'reminderEnabled': true,
        'reminderMinutes': 25,
        'reminderSound': 'vibrate',
      },
      'isha': {
        'enabled': false,
        'sound': 'silent',
        'ringInSilent': false,
        'reminderEnabled': false,
        'reminderMinutes': 10,
        'reminderSound': 'tone',
      },
    },
    'stripStyle': {
      'expanded': true,
      'showCountdown': false,
      'highlight': 'indigo',
      'background': 'sand',
      'shape': 'pill',
    },
    'alertsIntroSeen': true,
    'xiaomiAutostartConfirmed': true,
    'xiaomiBatteryConfirmed': true,
    'hasCompletedOnboarding': true,
    'showSplashOnLaunch': false,
    'notificationHintDismissed': true,
    'downloadHintSeen': true,
    'tapAction': 'options',
    'holdHintSeen': true,
    'keepScreenOn': false,
    'calculationMethod': 'karachi',
    'asrSchool': 'hanafi',
  };

  test('everything saved by 1.4.0 loads, and what is new has a default', () {
    final model = SettingsModel.fromMap(saved);
    expect(model.isArabic, isFalse);
    expect(model.is24HourFormat, isTrue);
    expect(model.theme, AppThemeChoice.dark);
    expect(model.mushafPaper, MushafPaper.green);
    expect(model.pageBrightness, .85);
    expect(model.readingMode, MushafReadingMode.scroll);
    expect(model.playbackSpeed, 1.25);
    expect(model.defaultReciter, Reciter.husary);
    expect(model.isPrayerStripPinned, isTrue);
    expect(
      model.prayerAlerts[PrayerName.fajr],
      const PrayerAlert(
        ringInSilent: true,
        reminderEnabled: true,
        reminderMinutes: 25,
        reminderSound: ReminderSound.vibrate,
      ),
    );
    expect(
      model.prayerAlerts[PrayerName.isha],
      const PrayerAlert(enabled: false, sound: PrayerSound.silent),
    );
    expect(
      model.stripStyle,
      const StripStyle(
        expanded: true,
        showCountdown: false,
        highlight: StripHighlight.indigo,
        background: StripBackground.sand,
        shape: StripShape.pill,
      ),
    );
    expect(model.xiaomiAutostartConfirmed, isTrue);
    expect(model.xiaomiBatteryConfirmed, isTrue);
    expect(model.hasCompletedOnboarding, isTrue);
    expect(model.tapAction, LeafTapAction.options);
    expect(model.hintSeen, isTrue);
    expect(model.keepScreenOn, isFalse);
    expect(model.calculationMethod, CalculationMethod.karachi);
    expect(model.asrSchool, AsrSchool.hanafi);

    expect(model.stripStyle.look, StripLook.system);
    expect(model.haptics, isTrue);
    expect(model.xiaomiLockConfirmed, isFalse);
  });

  test('saving again keeps the old strip colours beside the new look', () {
    final model = SettingsModel.fromMap(saved);
    final again = SettingsModel.fromMap(
      model
          .copyWith(stripStyle: model.stripStyle.copyWith(look: StripLook.dark))
          .toMap(),
    );
    expect(again.stripStyle.look, StripLook.dark);
    expect(again.stripStyle.highlight, StripHighlight.indigo);
    expect(again.stripStyle.background, StripBackground.sand);
    expect(again.stripStyle.shape, StripShape.pill);
    expect(
      again,
      model.copyWith(
        stripStyle: model.stripStyle.copyWith(look: StripLook.dark),
      ),
    );
  });
}
