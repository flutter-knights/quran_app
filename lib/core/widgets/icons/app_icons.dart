import 'package:hugeicons/hugeicons.dart';

typedef IconPaths = List<List<dynamic>>;

class AppIconData {
  const AppIconData(this.paths, {this.mirrors = false, this.solid = false});

  final IconPaths paths;
  final bool mirrors;
  final bool solid;
}

abstract final class AppIcons {
  static const today = AppIconData([
    [
      'path',
      {
        'd': 'M2.5 17.5H21.5',
        'stroke': 'currentColor',
        'strokeWidth': '1.5',
        'strokeLinecap': 'round',
      },
    ],
    [
      'circle',
      {
        'cx': '12',
        'cy': '13',
        'r': '4.5',
        'stroke': 'currentColor',
        'strokeWidth': '1.5',
      },
    ],
    [
      'circle',
      {'cx': '12', 'cy': '4.6', 'r': '1.6', 'fill': 'currentColor'},
    ],
  ]);
  static const mushaf = AppIconData(HugeIcons.strokeRoundedQuran01);
  static const read = AppIconData(HugeIcons.strokeRoundedBookOpen01);
  static const adhkar = AppIconData(HugeIcons.strokeRoundedTasbih);
  static const hadith = AppIconData(HugeIcons.strokeRoundedBooks01);
  static const search = AppIconData(HugeIcons.strokeRoundedSearch01);
  static const settings = AppIconData(HugeIcons.strokeRoundedSettings01);
  static const sliders = AppIconData(HugeIcons.strokeRoundedSlidersHorizontal);
  static const filter = AppIconData(HugeIcons.strokeRoundedFilterHorizontal);
  static const qibla = AppIconData(HugeIcons.strokeRoundedKaaba01);
  static const dua = AppIconData(HugeIcons.strokeRoundedDua);
  static const fasil = AppIconData(HugeIcons.strokeRoundedBookmark02);
  static const places = AppIconData(HugeIcons.strokeRoundedAllBookmark);
  static const location = AppIconData(HugeIcons.strokeRoundedLocation01);
  static const bell = AppIconData(HugeIcons.strokeRoundedNotification02);
  static const bellOff = AppIconData(HugeIcons.strokeRoundedNotificationOff02);
  static const adhan = AppIconData(HugeIcons.strokeRoundedVolumeHigh);
  static const tone = AppIconData(HugeIcons.strokeRoundedNotification01);
  static const vibrate = AppIconData(HugeIcons.strokeRoundedSmartPhone01);
  static const mute = AppIconData(HugeIcons.strokeRoundedVolumeOff);
  static const volume = AppIconData(HugeIcons.strokeRoundedVolumeLow);
  static const play = AppIconData(HugeIcons.strokeRoundedPlay, solid: true);
  static const pause = AppIconData(HugeIcons.strokeRoundedPause, solid: true);
  static const next = AppIconData(HugeIcons.strokeRoundedNext, mirrors: true);
  static const prev = AppIconData(
    HugeIcons.strokeRoundedPrevious,
    mirrors: true,
  );
  static const repeat = AppIconData(HugeIcons.strokeRoundedRepeat);
  static const repeatOne = AppIconData(HugeIcons.strokeRoundedRepeatOne01);
  static const timer = AppIconData(HugeIcons.strokeRoundedTimer02);
  static const clock = AppIconData(HugeIcons.strokeRoundedClock01);
  static const reciter = AppIconData(HugeIcons.strokeRoundedMic01);
  static const listen = AppIconData(HugeIcons.strokeRoundedHeadphones);
  static const speed = AppIconData(HugeIcons.strokeRoundedDashboardSpeed01);
  static const download = AppIconData(HugeIcons.strokeRoundedDownload01);
  static const offline = AppIconData(HugeIcons.strokeRoundedWifiOff01);
  static const share = AppIconData(HugeIcons.strokeRoundedShare03);
  static const copy = AppIconData(HugeIcons.strokeRoundedCopy01);
  static const textSize = AppIconData(HugeIcons.strokeRoundedTextFont);
  static const back = AppIconData(
    HugeIcons.strokeRoundedArrowLeft01,
    mirrors: true,
  );
  static const forward = AppIconData(
    HugeIcons.strokeRoundedArrowRight01,
    mirrors: true,
  );
  static const up = AppIconData(HugeIcons.strokeRoundedArrowUp01);
  static const down = AppIconData(HugeIcons.strokeRoundedArrowDown01);
  static const close = AppIconData(HugeIcons.strokeRoundedCancel01);
  static const check = AppIconData(HugeIcons.strokeRoundedTick02);
  static const done = AppIconData(HugeIcons.strokeRoundedCheckmarkCircle02);
  static const warn = AppIconData(HugeIcons.strokeRoundedAlert02);
  static const error = AppIconData(HugeIcons.strokeRoundedAlertCircle);
  static const info = AppIconData(HugeIcons.strokeRoundedInformationCircle);
  static const more = AppIconData(HugeIcons.strokeRoundedMoreVertical);
  static const undo = AppIconData(HugeIcons.strokeRoundedUndo03);
  static const refresh = AppIconData(HugeIcons.strokeRoundedRefresh);
  static const delete = AppIconData(HugeIcons.strokeRoundedDelete02);
  static const edit = AppIconData(HugeIcons.strokeRoundedEdit02);
  static const calendar = AppIconData(HugeIcons.strokeRoundedCalendar03);
  static const theme = AppIconData(HugeIcons.strokeRoundedPaintBoard);
  static const image = AppIconData(HugeIcons.strokeRoundedImage01);
  static const video = AppIconData(HugeIcons.strokeRoundedVideo01);
  static const save = AppIconData(HugeIcons.strokeRoundedFavourite);
  static const sun = AppIconData(HugeIcons.strokeRoundedSun03);
  static const moon = AppIconData(HugeIcons.strokeRoundedMoon02);
  static const list = AppIconData(
    HugeIcons.strokeRoundedListView,
    mirrors: true,
  );
  static const menu = AppIconData(HugeIcons.strokeRoundedMenu01);
  static const language = AppIconData(HugeIcons.strokeRoundedLanguageCircle);
  static const globe = AppIconData(HugeIcons.strokeRoundedGlobe02);
  static const lock = AppIconData(HugeIcons.strokeRoundedSquareLock02);
  static const touch = AppIconData(HugeIcons.strokeRoundedTouch01);
  static const battery = AppIconData(HugeIcons.strokeRoundedBatteryLow);
  static const tafsir = AppIconData(HugeIcons.strokeRoundedNote01);
  static const sunrise = AppIconData(HugeIcons.strokeRoundedSunrise);
  static const sunset = AppIconData(HugeIcons.strokeRoundedSunset);
  static const travel = AppIconData(HugeIcons.strokeRoundedAirplane01);
  static const home = AppIconData(HugeIcons.strokeRoundedHome02);
  static const mosque = AppIconData(HugeIcons.strokeRoundedMosque01);
  static const prayer = AppIconData(HugeIcons.strokeRoundedPrayerRug01);
  static const distress = AppIconData(HugeIcons.strokeRoundedHeartbreak);
  static const ill = AppIconData(HugeIcons.strokeRoundedHospital01);
  static const night = AppIconData(HugeIcons.strokeRoundedBed);
  static const rain = AppIconData(HugeIcons.strokeRoundedCloudAngledRain);
  static const wake = AppIconData(HugeIcons.strokeRoundedAlarmClock);
  static const privacy = AppIconData(HugeIcons.strokeRoundedSecurityCheck);
  static const help = AppIconData(HugeIcons.strokeRoundedHelpCircle);
  static const pin = AppIconData(HugeIcons.strokeRoundedPin);
  static const view = AppIconData(HugeIcons.strokeRoundedView);
  static const minus = AppIconData(HugeIcons.strokeRoundedRemove01);
  static const plus = AppIconData(HugeIcons.strokeRoundedAdd01);
  static const storage = AppIconData(HugeIcons.strokeRoundedLayers01);
  static const quote = AppIconData(HugeIcons.strokeRoundedQuoteDown);
  static const stop = AppIconData(HugeIcons.strokeRoundedStop, solid: true);
  static const phone = AppIconData(HugeIcons.strokeRoundedSmartPhone01);
  static const compass = AppIconData(HugeIcons.strokeRoundedCompass);
}
