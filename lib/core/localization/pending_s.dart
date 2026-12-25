// ignore_for_file: non_constant_identifier_names
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

class PendingS {
  const PendingS._(this._ar);

  final bool _ar;

  static PendingS of(BuildContext context) =>
      PendingS._(Localizations.localeOf(context).languageCode == 'ar');

  static PendingS forLanguage(String languageCode) =>
      PendingS._(languageCode == 'ar');

  static PendingS get current =>
      PendingS._(Intl.getCurrentLocale().startsWith('ar'));

  String get alerts_status_ok => _ar ? 'التنبيهات تعمل' : 'Alerts are on';
  String get alerts_status_attention =>
      _ar ? 'إعداد يحتاج إلى إجراء' : 'A setting needs attention';
  String get alerts_status_off => _ar
      ? 'الإشعارات غير مسموحة، فلن يصل الأذان'
      : 'Notifications are off, so no adhan will arrive';
  String get alerts_prayersSection => _ar ? 'الصلوات' : 'Prayers';
  String get alerts_silentTruth => _ar
      ? 'يتبع الصوت وضع الهاتف الصامت، إلا للصلوات المفعّل لها «يرن حتى في الوضع الصامت».'
      : 'Sound follows your phone\'s silent mode, except for prayers set to ring in silent mode.';
  String get alerts_iosTruth => _ar
      ? 'على iPhone يعمل مقطع قصير من الأذان، ويتبع زر الصامت.'
      : 'On iPhone a short adhan clip plays and follows the mute switch.';
  String get alerts_stripRow_title =>
      _ar ? 'شريط أوقات الصلاة' : 'Prayer times strip';
  String get alerts_stripRow_on => _ar ? 'مفعّل' : 'On';
  String get alerts_stripRow_onExpanded =>
      _ar ? 'مفعّل، عرض موسّع' : 'On, expanded view';
  String get alerts_stripRow_off => _ar ? 'متوقف' : 'Off';
  String get alerts_timesSection => _ar ? 'مواقيت الصلاة' : 'Prayer times';
  String get alerts_autoMethodReason => _ar
      ? 'تُختار الطريقة تلقائيًا حسب بلدك.'
      : 'The method is chosen automatically from your country.';
  String get alerts_testCaption => _ar
      ? 'يصل بعد ثوانٍ إذا كانت الإشعارات مسموحة.'
      : 'Arrives in a few seconds if notifications are allowed.';
  String get alerts_testBlocked => _ar
      ? 'لن يعمل الأذان: الإشعارات غير مسموحة.'
      : 'Nothing will play: notifications are off.';
  String get alerts_testFailed => _ar
      ? 'تعذّر جدولة الأذان التجريبي، حاول مرة أخرى.'
      : 'Couldn\'t schedule the test adhan. Try again.';
  String get alerts_summary_off => _ar ? 'متوقف' : 'Off';
  String get alerts_summary_ringsInSilent =>
      _ar ? 'يرن في الوضع الصامت' : 'rings in silent mode';
  String alerts_summary_reminder(String minutes) =>
      _ar ? 'تذكير قبل $minutes' : 'reminder $minutes before';
  String get alerts_sound_adhan => _ar ? 'الأذان' : 'Adhan';
  String get alerts_sound_fajrAdhan => _ar ? 'أذان الفجر' : 'Fajr adhan';
  String get alerts_sound_adhanClip => _ar ? 'مقطع من الأذان' : 'Adhan clip';
  String get alerts_sound_fajrAdhanClip =>
      _ar ? 'مقطع من أذان الفجر' : 'Fajr adhan clip';
  String get alerts_sound_tone => _ar ? 'نغمة الإشعار' : 'Notification tone';
  String get alerts_sound_vibrate => _ar ? 'اهتزاز فقط' : 'Vibrate only';
  String get alerts_sound_silent => _ar ? 'بدون صوت' : 'Silent';
  String get alerts_sheet_atTime => _ar ? 'عند وقت الصلاة' : 'At prayer time';
  String get alerts_sheet_alertSwitch =>
      _ar ? 'تنبيه وقت الصلاة' : 'Prayer-time alert';
  String get alerts_sheet_sound => _ar ? 'الصوت' : 'Sound';
  String get alerts_sheet_ringInSilent =>
      _ar ? 'يرن حتى في الوضع الصامت' : 'Ring even in silent mode';
  String get alerts_sheet_ringInSilentSub => _ar
      ? 'بصوت المنبّه، فقد يرن رغم «عدم الإزعاج»، في اجتماع أو في المسجد.'
      : 'Uses alarm volume, so it may ring through Do Not Disturb, in a meeting or at the mosque.';
  String get alerts_sheet_beforeTime =>
      _ar ? 'التذكير قبل الصلاة' : 'Reminder before prayer';
  String get alerts_sheet_reminderSwitch =>
      _ar ? 'تذكير قبل الصلاة' : 'Remind me before';
  String alerts_sheet_reminderValue(String minutes) =>
      _ar ? 'قبل $minutes' : '$minutes before';
  String alerts_sheet_reminderArrives(String time) =>
      _ar ? 'يصلك $time' : 'Arrives at $time';
  String get alerts_sheet_reminderSound =>
      _ar ? 'صوت التذكير' : 'Reminder sound';
  String get alerts_sheet_reminderDisabled => _ar
      ? 'يتوقف التذكير مع إيقاف تنبيه وقت الصلاة.'
      : 'The reminder is off while the prayer-time alert is off.';
  String get alerts_picker_prayerSound =>
      _ar ? 'صوت وقت الصلاة' : 'Prayer-time sound';
  String get alerts_picker_silentSub =>
      _ar ? 'يظهر الإشعار دون صوت' : 'The notification shows without sound';
  String alerts_picker_preview(String sound) =>
      _ar ? 'معاينة $sound' : 'Preview $sound';
  String get alerts_picker_stopPreview =>
      _ar ? 'إيقاف المعاينة' : 'Stop preview';
  String get alerts_picker_previewing => _ar ? 'معاينة الآن' : 'Previewing';
  String get strip_title => _ar ? 'شريط أوقات الصلاة' : 'Prayer times strip';
  String get strip_show => _ar ? 'إظهار الشريط' : 'Show the strip';
  String get strip_expanded => _ar ? 'استخدام عرض موسّع' : 'Use expanded view';
  String get strip_countdown => _ar ? 'إظهار العدّاد' : 'Show countdown';
  String get strip_countdownNote => _ar
      ? 'أرقام العدّاد تتبع لغة الهاتف'
      : 'Countdown digits follow the phone\'s language';
  String get strip_highlight => _ar ? 'لون التمييز' : 'Highlight colour';
  String get strip_background => _ar ? 'لون الخلفية' : 'Background colour';
  String get strip_shape => _ar ? 'شكل التمييز' : 'Highlight shape';
  String get strip_note => _ar
      ? 'يلوّن مساحة الأوقات فقط، ويبقى رأس الإشعار بلون النظام.'
      : 'Colours only the times area; the notification header keeps the system colour.';
  String get strip_previewCollapsed => _ar ? 'مطويّ' : 'Collapsed';
  String get strip_previewExpanded => _ar ? 'موسّع' : 'Expanded';
  String get strip_next => _ar ? 'التالية' : 'Next';
  String strip_nextIn(String prayer) => _ar ? '$prayer بعد' : '$prayer in';
  String get strip_color_app => _ar ? 'لون التطبيق' : 'App colour';
  String get strip_color_darkGreen => _ar ? 'أخضر داكن' : 'Dark green';
  String get strip_color_emerald => _ar ? 'زمردي' : 'Emerald';
  String get strip_color_blue => _ar ? 'أزرق' : 'Blue';
  String get strip_color_indigo => _ar ? 'نيلي' : 'Indigo';
  String get strip_color_maroon => _ar ? 'عنابي' : 'Maroon';
  String get strip_color_bronze => _ar ? 'برونزي' : 'Bronze';
  String get strip_bg_auto => _ar ? 'تلقائي حسب النظام' : 'Automatic (system)';
  String get strip_bg_mint => _ar ? 'نعناعي' : 'Mint';
  String get strip_bg_sand => _ar ? 'رملي' : 'Sand';
  String get strip_bg_sky => _ar ? 'سماوي' : 'Sky';
  String get strip_bg_rose => _ar ? 'وردي' : 'Rose';
  String get strip_shape_none => _ar ? 'بدون' : 'None';
  String get strip_shape_rounded => _ar ? 'مستطيل مستدير' : 'Rounded rectangle';
  String get strip_shape_pill => _ar ? 'كبسولة' : 'Pill';
  String get strip_shape_outline => _ar ? 'إطار' : 'Outline';
  String get rel_title => _ar ? 'حالة التنبيهات' : 'Alert status';
  String get rel_needsAction => _ar ? 'يحتاج إجراء' : 'Needs action';
  String get rel_working => _ar ? 'يعمل' : 'Working';
  String get rel_notifications => _ar ? 'الإشعارات' : 'Notifications';
  String get rel_exactAlarms => _ar ? 'المنبهات الدقيقة' : 'Exact alarms';
  String get rel_battery => _ar ? 'تحسين البطارية' : 'Battery optimisation';
  String get rel_allowed => _ar ? 'مسموحة' : 'Allowed';
  String get rel_blocked => _ar ? 'غير مسموحة' : 'Not allowed';
  String get rel_batteryRestricted => _ar ? 'مقيّد' : 'Restricted';
  String get rel_batteryUnrestricted => _ar ? 'بدون قيود' : 'Unrestricted';
  String get rel_batteryHint => _ar
      ? 'قد يؤخّر النظام الأذان أو يوقفه. يلزم اختيار «بدون قيود».'
      : 'The system may delay or stop the adhan. Choose «Unrestricted».';
  String get rel_openSettings => _ar ? 'فتح الإعداد' : 'Open setting';
  String get rel_xiaomiSection => _ar ? 'هواتف شاومي' : 'Xiaomi phones';
  String get rel_unverifiable => _ar
      ? 'لا يستطيع التطبيق قراءة هذا الإعداد، فيكفي تأكيده مرة واحدة.'
      : 'The app can\'t read this setting; confirm it once.';
  String get rel_autostart =>
      _ar ? 'تفعيل التشغيل التلقائي' : 'Turn on autostart';
  String get rel_autostartSub => _ar
      ? 'للسماح بالتنبيه بعد إغلاق التطبيق.'
      : 'Lets alerts arrive after the app is closed.';
  String get rel_xiaomiBattery => _ar
      ? 'اختيار «بدون قيود» في توفير البطارية'
      : 'Choose «No restrictions» in battery saver';
  String get rel_xiaomiBatterySub =>
      _ar ? 'لمنع تأخير الأذان.' : 'Stops the adhan from being delayed.';
  String get rel_lockApp =>
      _ar ? 'قفل التطبيق في التطبيقات الأخيرة' : 'Lock the app in recent apps';
  String get rel_lockAppSub => _ar
      ? 'بسحب بطاقته إلى الأسفل حتى يظهر القفل، وتجنّب «مسح الكل» قبل ذلك.'
      : 'Pull its card down until the lock shows, and avoid «Clear all» before that.';
  String get rel_done => _ar ? 'تمّ' : 'Done';
  String get rel_test => _ar ? 'اختبار الأذان' : 'Test the adhan';
  String get onb_alerts_title => _ar ? 'تنبيهات الصلاة' : 'Prayer alerts';
  String get onb_alerts_atTime => _ar ? 'عند وقت الصلاة' : 'At prayer time';
  String get onb_alerts_none => _ar ? 'بدون تنبيه' : 'No alert';
  String get onb_alerts_reminder =>
      _ar ? 'تذكير قبل الصلاة' : 'Reminder before prayer';
  String get onb_alerts_reminderNone => _ar ? 'بدون' : 'None';
  String get onb_later => _ar ? 'لاحقًا' : 'Later';
  String get onb_exactAlarmsWhy => _ar
      ? 'يلزم السماح بها ليصل الأذان في وقته تمامًا.'
      : 'Needed for the adhan to arrive right on time.';
  String get upg_title =>
      _ar ? 'تحسينات في تنبيهات الصلاة' : 'Prayer alerts improved';
  String get upg_silent => _ar
      ? 'يتبع الأذان الآن وضع الهاتف الصامت. لتشغيله رغم الصامت: «يرن حتى في الوضع الصامت» لكل صلاة.'
      : 'The adhan now follows silent mode. To ring anyway, turn on «Ring even in silent mode» for a prayer.';
  String get upg_reminder => _ar
      ? 'تذكير قبل الصلاة من دقيقة إلى ٦٠ دقيقة، بصوت مستقل.'
      : 'A reminder from 1 to 60 minutes before, with its own sound.';
  String get upg_exactAlarms => _ar
      ? 'المنبهات الدقيقة غير مسموحة، فقد يتأخر الأذان.'
      : 'Exact alarms are not allowed, so the adhan may be late.';
  String get upg_review => _ar ? 'مراجعة الإعدادات' : 'Review settings';
  String missed_title(String prayer) =>
      _ar ? 'فاتك تنبيه $prayer' : 'You missed the $prayer alert';
  String get missed_body => _ar
      ? 'أوقف النظام التطبيق في الخلفية غالبًا. إعدادان على هاتفك يمنعان تكرار ذلك.'
      : 'The system most likely stopped the app in the background. Two settings on your phone prevent this.';
  String get missed_bodyGeneric => _ar
      ? 'قد يكون النظام أوقف التطبيق أو أخّره. صفحة حالة التنبيهات تبيّن ما يلزم تغييره.'
      : 'The system may have stopped or delayed the app. Alert status shows what to change.';
  String late_title(String prayer) =>
      _ar ? 'تأخّر تنبيه $prayer' : 'The $prayer alert was late';
  String get missed_fix => _ar ? 'إصلاح الآن' : 'Fix now';
  String home_untilSunrise(String time) =>
      _ar ? 'متبقي $time على الشروق' : '$time remaining until sunrise';
  String get mushaf_paper_cream => _ar ? 'كريمي' : 'Cream';
  String get mushaf_paper_sepia => _ar ? 'سيبيا' : 'Sepia';
  String get mushaf_paper_green => _ar ? 'أخضر' : 'Green';
  String get mushaf_paper_gray => _ar ? 'أبيض' : 'White';
  String get mushaf_paper_night => _ar ? 'ليلي' : 'Night';
  String get mushaf_paper_slateNight => _ar ? 'ليلي أزرق' : 'Blue night';

  String get mushaf_endRecitation => _ar ? 'إنهاء التلاوة' : 'End recitation';
  String get mushaf_retry => _ar ? 'إعادة المحاولة' : 'Try again';
  String get mushaf_pageLoadFailed =>
      _ar ? 'تعذّر تحميل الصفحة' : 'Couldn\'t load the page';
  String get mushaf_playFromSurahStart =>
      _ar ? 'استماع من بداية السورة' : 'Listen from the start of the surah';
  String mushaf_audioError(String surah, String ayah) => _ar
      ? 'تعذّر تشغيل الآية $ayah من سورة $surah'
      : 'Couldn\'t play ayah $ayah of $surah';
  String mushaf_nowReciting(String surah, String ayah, String page) => _ar
      ? 'يُتلى الآن: $surah $ayah، صفحة $page'
      : 'Now reciting: $surah $ayah, page $page';
  String get mushaf_returnToReciting =>
      _ar ? 'العودة إلى الآية المتلوّة' : 'Back to the recited ayah';
  String player_untilSurahEnd(String reciter) =>
      _ar ? '$reciter، حتى نهاية السورة' : '$reciter, to the end of the surah';
  String player_untilPageEnd(String reciter) =>
      _ar ? '$reciter، حتى نهاية الصفحة' : '$reciter, to the end of the page';
  String get player_previous => _ar ? 'السابقة' : 'Previous';
  String get player_next => _ar ? 'التالية' : 'Next';
  String get player_resume => _ar ? 'متابعة' : 'Resume';
  String get player_repeatOnce => _ar ? 'مرة واحدة' : 'once';
  String get player_repeatForever => _ar ? 'بلا توقف' : 'endless';
  String player_repeatCounts(String ayah, String passage) =>
      _ar ? 'الآية ×$ayah، المقطع ×$passage' : 'ayah ×$ayah, passage ×$passage';
  String get player_repeatTitle => _ar ? 'التكرار' : 'Repeat';
  String get mushaf_audioErrorHint => _ar
      ? 'تحقق من الاتصال بالإنترنت، ثم أعِد المحاولة'
      : 'Check your internet connection, then try again';
  String get playback_repeatEachAyah =>
      _ar ? 'تكرار كل آية' : 'Repeat each ayah';
  String get playback_repeatPassage =>
      _ar ? 'تكرار المقطع' : 'Repeat the passage';
  String playback_crossSurahRange(String from, String to) =>
      _ar ? 'من $from إلى $to' : 'From $from to $to';
  String playback_mediaTitle(String surah, String ayah) =>
      _ar ? '$surah، الآية $ayah' : '$surah, ayah $ayah';
  String get playback_mediaAlbum => _ar ? 'القرآن الكريم' : 'The Holy Quran';
  String get playback_channelName => _ar ? 'تلاوة القرآن' : 'Quran recitation';
  String get surahDownload_download => _ar ? 'تنزيل السورة' : 'Download surah';
  String get surahDownload_hint => _ar
      ? 'يمكنك تنزيل السورة لتستمع دون إنترنت'
      : 'You can download the surah to listen offline';
  String get surahDownload_cancel => _ar ? 'إلغاء التنزيل' : 'Cancel download';
  String get surahDownload_saved =>
      _ar ? 'محفوظة للاستماع دون إنترنت' : 'Saved for offline listening';
  String get surahDownload_delete => _ar ? 'حذف التنزيل' : 'Delete download';
  String get surahDownload_failed =>
      _ar ? 'تعذّر التنزيل، أعِد المحاولة' : 'Download failed, try again';
  String surahDownload_progress(String percent) =>
      _ar ? 'جارٍ التنزيل $percent٪' : 'Downloading $percent%';

  String head_juz(String juz) => _ar ? 'الجزء $juz' : 'Juzʼ $juz';
  String foot_pageHizb(String page, String hizb) =>
      _ar ? 'صفحة $page · الحزب $hizb' : 'Page $page · hizb $hizb';
  String get foot_listen => _ar ? 'استماع' : 'Listen';
  String get foot_previousPage => _ar ? 'الصفحة السابقة' : 'Previous page';
  String get foot_nextPage => _ar ? 'الصفحة التالية' : 'Next page';
  String notice_returnToPage(String page) =>
      _ar ? 'العودة إلى صفحة $page' : 'Back to page $page';
  String get notice_tapHint => _ar
      ? 'اضغط مطولًا على الآية لمعناها، واضغط الصفحة للأزرار'
      : 'Hold an ayah for its meaning; tap the page for controls';
  String get notice_gotIt => _ar ? 'فهمت' : 'Got it';

  String get leaf_listenFromHere => _ar ? 'استماع من هنا' : 'Listen from here';
  String get leaf_saveAyah => _ar ? 'حفظ الآية' : 'Save ayah';
  String leaf_pageJuz(String page, String juz) =>
      _ar ? 'صفحة $page · الجزء $juz' : 'Page $page · Juz $juz';
  String get leaf_saved => _ar ? 'محفوظة' : 'Saved';
  String get leaf_fasil => _ar ? 'فاصل' : 'Marker';
  String get leaf_tafsir => _ar ? 'تفسير الآية' : 'Ayah tafsir';
  String get tafsir_muyassar =>
      _ar ? 'التفسير الميسر' : 'Al-Tafsir al-Muyassar';
  String get tafsir_bookCaption => _ar
      ? 'يُحمَّل من الإنترنت ثم يُحفظ على الجهاز'
      : 'Loaded from the internet, then saved on the device';
  String get tafsir_source => _ar
      ? 'المصدر: التفسير الميسر، مجمع الملك فهد، عبر alquran.cloud'
      : 'Source: Al-Tafsir al-Muyassar, King Fahd Complex, via alquran.cloud';
  String get tafsir_loadFailed =>
      _ar ? 'تعذّر تحميل التفسير' : 'Couldn\'t load the tafsir';
  String get tafsir_backToMushaf =>
      _ar ? 'العودة إلى المصحف' : 'Back to the mushaf';
  String get leaf_sajda => _ar ? 'سجدة' : 'Sajda';
  String mushaf_surahTitle(String surah) =>
      _ar ? 'سورة $surah' : 'Surah $surah';
  String mushaf_surahCaption(String place, String ayahs) =>
      _ar ? '$place، $ayahs' : '$place, $ayahs';
  String get mushaf_playWholePage =>
      _ar ? 'استماع الصفحة كاملة' : 'Listen to the whole page';
  String get menu_places => _ar ? 'أماكني' : 'My places';
  String get menu_display => _ar ? 'العرض' : 'Display';
  String get menu_searchHint =>
      _ar ? 'اسم سورة أو رقم صفحة' : 'Surah name or page number';
  String menu_pageResult(String page, String surah, String juz) =>
      _ar ? 'صفحة $page، $surah، الجزء $juz' : 'Page $page, $surah, juzʼ $juz';
  String get menu_go => _ar ? 'انتقال' : 'Go';
  String get menu_pageRangeError =>
      _ar ? 'اكتب رقمًا من ١ إلى ٦٠٤' : 'Enter a number from 1 to 604';
  String get menu_youAreHere => _ar ? 'أنت هنا' : 'You are here';
  String mushaf_pageNumber(String page) => _ar ? 'صفحة $page' : 'Page $page';
  String get display_paper => _ar ? 'لون الورق' : 'Paper colour';
  String get display_readingMode => _ar ? 'طريقة القراءة' : 'Reading mode';
  String get display_keepScreenOn =>
      _ar ? 'إبقاء الشاشة مضيئة' : 'Keep the screen on';
  String get display_tapAction =>
      _ar ? 'عند الضغط المطوّل على الآية' : 'When you press and hold an ayah';
  String get display_tapMeaning => _ar ? 'المعنى' : 'Meaning';
  String get display_tapOptions => _ar ? 'الخيارات' : 'Options';
  String get display_done => _ar ? 'تم' : 'Done';

  String get fasil_wird => _ar ? 'الورد' : 'Wird';
  String get fasil_hifz => _ar ? 'الحفظ' : 'Memorisation';
  String get fasil_muraja => _ar ? 'المراجعة' : 'Review';
  String places_position(String place, String page) =>
      _ar ? '$place، صفحة $page' : '$place, page $page';
  String places_today(String time) => _ar ? 'اليوم $time' : 'Today $time';
  String places_yesterday(String time) => _ar ? 'أمس $time' : 'Yesterday $time';
  String fasil_movedAt(String when) => _ar ? 'نُقل $when' : 'Moved $when';
  String savedAyat_savedAt(String when) => _ar ? 'حُفظت $when' : 'Saved $when';
  String get fasil_title => _ar ? 'الفواصل' : 'Markers';
  String get fasil_notPlaced => _ar ? 'غير موضوع' : 'Not placed';
  String get fasil_moveHere => _ar ? 'نقل إلى هنا' : 'Move here';
  String fasil_moveNamedHere(String name) =>
      _ar ? 'نقل $name إلى هنا' : 'Move $name here';
  String get fasil_placeHere => _ar ? 'ضع هنا' : 'Place here';
  String fasil_placeNamedHere(String name) =>
      _ar ? 'ضع $name هنا' : 'Place $name here';
  String get fasil_savePage => _ar ? 'احفظ هذه الصفحة' : 'Save this page';
  String fasil_pageCaption(String page, String surah, String juz) => _ar
      ? 'صفحة $page · $surah · الجزء $juz'
      : 'Page $page · $surah · Juz $juz';
  String fasil_ayahTitle(String place) =>
      _ar ? 'ضع فاصلًا عند $place' : 'Place a marker at $place';
  String get fasil_ayahCaption => _ar
      ? 'اختر الشريط، ويمكنك التراجع بعدها.'
      : 'Pick a ribbon; you can undo it.';
  String get fasil_here => _ar ? 'هنا' : 'Here';
  String get fasil_allPlaces => _ar ? 'كل أماكني' : 'All my places';
  String fasil_clusterLabel(String names) =>
      _ar ? 'الفواصل: $names' : 'Markers: $names';
  String fasil_moved(String name, String place) =>
      _ar ? 'نُقل فاصل $name إلى $place' : 'Moved the $name marker to $place';
  String fasil_placed(String name, String place) =>
      _ar ? 'وُضع فاصل $name عند $place' : 'Placed the $name marker at $place';
  String get places_continue => _ar ? 'متابعة القراءة' : 'Continue reading';
  String get places_continueCaption => _ar
      ? 'تُحفظ وحدها حيث تقرأ، ولا تغيّرها الانتقالات'
      : 'Saved by itself where you read; jumps don\'t change it';
  String places_page(String page) => _ar ? 'صفحة $page' : 'Page $page';
  String get places_savedAyat => _ar ? 'الآيات المحفوظة' : 'Saved ayat';
  String get places_noSavedAyat =>
      _ar ? 'لا توجد آيات محفوظة بعد' : 'No saved ayat yet';
  String get places_writeFailed =>
      _ar ? 'تعذّر الحفظ، حاول مرة أخرى' : 'Couldn\'t save. Try again.';
  String get places_rename => _ar ? 'تسمية' : 'Rename';
  String get places_renameTitle => _ar ? 'تسمية الفاصل' : 'Rename marker';
  String get places_cancel => _ar ? 'إلغاء' : 'Cancel';
  String get places_remove => _ar ? 'إزالة' : 'Remove';
  String get places_more => _ar ? 'خيارات' : 'Options';
  String savedAyat_removed(String ayah, String surah) =>
      _ar ? 'أُزيلت الآية $ayah من $surah' : 'Removed ayah $ayah of $surah';
  String savedAyat_saved(String ayah, String surah) =>
      _ar ? 'حُفظت الآية $ayah من $surah' : 'Saved ayah $ayah of $surah';
  String get ayahShare_title => _ar ? 'مشاركة الآية' : 'Share ayah';
  String get ayahShare_addTafsir =>
      _ar ? 'إضافة التفسير الميسر' : 'Add Al-Tafsir al-Muyassar';
  String get ayahShare_textOnly => _ar ? 'نص فقط' : 'Text only';
  String get ayahShare_renderFailed =>
      _ar ? 'تعذّر تجهيز الصورة' : 'Couldn\'t prepare the image';
  String get ayahShare_image => _ar ? 'صورة' : 'Image';
  String get ayahShare_reel => _ar ? 'مقطع بالتلاوة' : 'Recitation clip';
  String get ayahShare_ayahCount => _ar ? 'عدد الآيات' : 'Number of ayat';
  String get ayahShare_addAyah => _ar ? 'إضافة آية' : 'Add an ayah';
  String get ayahShare_removeAyah => _ar ? 'حذف آية' : 'Remove an ayah';
  String ayahShare_recitedBy(String reciter) =>
      _ar ? 'بصوت $reciter' : 'Recited by $reciter';
  String get ayahShare_longClip => _ar
      ? 'قد تقصّ بعض التطبيقات المقاطع الأطول من ٦٠ ثانية'
      : 'Some apps may trim clips longer than 60 seconds';
  String get ayahShare_encoding =>
      _ar ? 'جارٍ تجهيز المقطع' : 'Preparing the clip';
  String get ayahShare_encodeFailed =>
      _ar ? 'تعذّر تجهيز المقطع' : 'Couldn\'t prepare the clip';
  String get ayahShare_audioFailed =>
      _ar ? 'تعذّر تحميل التلاوة' : 'Couldn\'t load the recitation';
  String get ayahShare_cancel => _ar ? 'إلغاء' : 'Cancel';
  String get ayahShare_capReached => _ar
      ? 'الآية التالية تتجاوز ٦٠ ثانية'
      : 'The next ayah would pass 60 seconds';
  String ayah_range_label(String surah, String from, String to) =>
      _ar ? 'سورة $surah، الآيات $from–$to' : 'Surah $surah, Ayat $from–$to';

  String alerts_minutes(num count) {
    final n = count.toInt();
    if (!_ar) return n == 1 ? '1 minute' : '$n minutes';
    if (n == 1) return 'دقيقة واحدة';
    if (n == 2) return 'دقيقتين';
    final mod = n % 100;
    if (mod >= 3 && mod <= 10) return '$n دقائق';
    return '$n دقيقة';
  }

  String alerts_enabledCount(num count) {
    final n = count.toInt();
    if (!_ar) {
      if (n == 0) return 'Off for all prayers';
      return n == 1 ? 'On for 1 prayer' : 'On for $n prayers';
    }
    if (n == 0) return 'متوقف لكل الصلوات';
    if (n == 1) return 'مفعّل لصلاة واحدة';
    if (n == 2) return 'مفعّل لصلاتين';
    final mod = n % 100;
    if (mod >= 3 && mod <= 10) return 'مفعّل لـ$n صلوات';
    return 'مفعّل لـ$n صلاة';
  }

  String get failure_timeout => _ar
      ? 'استغرق الخادم وقتًا طويلًا في الرد.'
      : 'Server took too long to respond.';
  String get failure_badCertificate =>
      _ar ? 'شهادة الأمان غير صالحة.' : 'Bad SSL certificate.';
  String get failure_noInternet =>
      _ar ? 'لا يوجد اتصال بالإنترنت.' : 'No internet connection.';
  String get failure_cancelled =>
      _ar ? 'أُلغي الطلب.' : 'Request was cancelled.';
  String get failure_unexpected =>
      _ar ? 'حدث خطأ غير متوقع.' : 'Unexpected error occurred.';
  String get failure_badRequest => _ar ? 'الطلب غير صالح.' : 'Bad request.';
  String get failure_unauthorized =>
      _ar ? 'الطلب غير مصرّح به.' : 'Unauthorized request.';
  String get failure_notFound => _ar
      ? 'لم يتم العثور على البيانات المطلوبة.'
      : 'Requested data not found.';
  String get failure_server =>
      _ar ? 'حدث خطأ في الخادم.' : 'Server error occurred.';
  String failure_serverStatus(int status) => _ar
      ? 'خطأ غير معروف في الخادم ($status).'
      : 'Unknown server error ($status).';
  String get failure_locationDisabled => _ar
      ? 'خدمة الموقع متوقفة. فعّل GPS من الإعدادات.'
      : 'Location services are disabled. Please enable GPS in settings.';
  String get failure_locationDeniedForever => _ar
      ? 'إذن الموقع مرفوض نهائيًا. فعّله يدويًا من إعدادات الجهاز.'
      : 'Location permission is permanently denied. You must enable it manually in your device settings.';
  String get failure_locationDenied => _ar
      ? 'تم رفض إذن الموقع. اسمح به لاستخدام الموقع.'
      : 'Location permission was denied. Please accept the request to use location.';
  String get failure_locationTimeout => _ar
      ? 'تعذّر تحديد الموقع خلال المهلة المحددة.'
      : 'Failed to get location within the specified time.';
  String get failure_locationUnknown => _ar
      ? 'حدث خطأ غير متوقع في تحديد الموقع.'
      : 'An unexpected location error occurred.';
  String get failure_cache => _ar
      ? 'تعذّر الوصول إلى البيانات المحفوظة.'
      : 'Couldn\'t access the saved data.';
  String get palette_neutralDark => _ar ? 'محايد داكن' : 'Neutral Dark';
  String get palette_neutralLight => _ar ? 'محايد فاتح' : 'Neutral Light';
  String get palette_slateDark => _ar ? 'أردوازي داكن' : 'Slate Dark';
  String get palette_slateLight => _ar ? 'أردوازي فاتح' : 'Slate Light';
  String get location_tryAgain => _ar ? 'إعادة المحاولة' : 'Try again';
  String get location_notFoundBody => _ar
      ? 'تعذّر تحديد موقعك. حاول مرة أخرى بعد قليل.'
      : 'We couldn\'t find your location. Try again in a moment.';
  String get location_updated => _ar ? 'تم تحديث الموقع' : 'Location updated';
  String get location_notFound =>
      _ar ? 'تعذّر تحديد موقعك' : 'Couldn\'t find your location';
  String get location_accessOff =>
      _ar ? 'الوصول إلى الموقع متوقف' : 'Location access is off';
  String get location_update => _ar ? 'تحديث الموقع' : 'Update location';
  String get location_yours => _ar ? 'موقعك' : 'Your location';
  String get prayer_notUpdatedYet => _ar ? 'لم تُحدَّث بعد' : 'Not updated yet';
  String get prayer_loadError => _ar
      ? 'تعذّر تحميل مواقيت الصلاة، تحقق من الاتصال بالإنترنت ثم أعِد المحاولة'
      : 'Couldn\'t load prayer times. Check your internet connection, then try again';
  String get adhkar_title => _ar ? 'الأذكار والأدعية' : 'Adhkar and du\'as';
  String get adhkar_quick => _ar ? 'الأذكار' : 'Adhkar';
  String get adhkar_favourites => _ar ? 'المفضلة' : 'Favourites';
  String get adhkar_search => _ar ? 'بحث في الأذكار' : 'Search adhkar';
  String get adhkar_searchHint =>
      _ar ? 'كلمة من الذكر أو عنوانه…' : 'A word from the text or title…';
  String get adhkar_searchEmpty =>
      _ar ? 'لا نتائج لهذا البحث' : 'No results for this search';
  String get adhkar_favouritesEmpty =>
      _ar ? 'لا أذكار محفوظة بعد' : 'Nothing saved yet';
  String get adhkar_favouritesHint => _ar
      ? 'بالضغط على القلب في أي ذكر أو دعاء يظهر هنا.'
      : 'Tap the heart on any dhikr or du\'a to keep it here.';
  String get adhkar_now => _ar ? 'وقتها الآن' : 'Now';
  String get adhkar_continue => _ar ? 'متابعة' : 'Continue';
  String get adhkar_start => _ar ? 'البدء' : 'Start';
  String get adhkar_done => _ar ? 'تمّت' : 'Done';
  String get adhkar_afterEachPrayer =>
      _ar ? 'بعد كل صلاة' : 'After every prayer';
  String get adhkar_anyTime => _ar ? 'في أي وقت' : 'Any time';
  String get adhkar_occasions =>
      _ar ? 'أدعية لكل حال' : 'Du\'as for every occasion';
  String get adhkar_footnote => _ar
      ? 'يضم هذا القسم ما أمكن توثيقه من كتب الحديث في التطبيق، وقد لا ترد فيه أذكار مشهورة.'
      : 'This section holds what could be traced to the app\'s own hadith books, so some well-known adhkar may be missing.';
  String get adhkar_times_1 => _ar ? 'مرة واحدة' : 'Once';
  String get adhkar_times_3 => _ar ? 'ثلاث مرات' : '3 times';
  String get adhkar_times_7 => _ar ? 'سبع مرات' : '7 times';
  String get adhkar_times_33 => _ar ? 'ثلاثًا وثلاثين مرة' : '33 times';
  String get adhkar_times_34 => _ar ? 'أربعًا وثلاثين مرة' : '34 times';
  String get adhkar_times_100 => _ar ? 'مئة مرة' : '100 times';
  String get adhkar_tapToCount => _ar ? 'العدّ باللمس' : 'Tap to count';
  String get adhkar_tapAfterReading =>
      _ar ? 'لمسة بعد القراءة' : 'Tap after reading';
  String get adhkar_tapToMoveOn => _ar ? 'لمسة للانتقال' : 'Tap to move on';
  String get adhkar_complete => _ar ? 'تمّ' : 'Complete';
  String get adhkar_list => _ar ? 'قائمة الأذكار' : 'List of adhkar';
  String get adhkar_options => _ar ? 'خيارات القراءة' : 'Reading options';
  String get adhkar_textSize => _ar ? 'حجم خط الذكر' : 'Text size';
  String get adhkar_textSmaller => _ar ? 'تصغير الخط' : 'Smaller text';
  String get adhkar_textLarger => _ar ? 'تكبير الخط' : 'Larger text';
  String get adhkar_autoAdvance =>
      _ar ? 'الانتقال التلقائي' : 'Move on by itself';
  String get adhkar_autoAdvanceBody => _ar
      ? 'إلى الذكر التالي بعد اكتمال العدّ'
      : 'To the next dhikr once the count is complete';
  String get adhkar_restart => _ar ? 'البدء من جديد' : 'Start again';
  String get adhkar_restartBody => _ar
      ? 'سيُمسح العدّ في هذه الأذكار.'
      : 'The counts in this set will be cleared.';
  String get adhkar_endTitle =>
      _ar ? 'تمّ بحمد الله' : 'Completed, praise be to Allah';
  String get adhkar_endReached =>
      _ar ? 'وصلت إلى آخر الأذكار' : 'The end of the set';
  String get adhkar_endLeft => _ar
      ? 'بقي في هذه الأذكار ما لم يكتمل عدّه.'
      : 'Some counts in this set are not complete.';
  String get adhkar_finishRest => _ar ? 'متابعة ما بقي' : 'Finish the rest';
  String get adhkar_backToHub => _ar ? 'العودة إلى الأذكار' : 'Back to adhkar';
  String get adhkar_source => _ar ? 'المصدر' : 'Source';
  String get adhkar_roleHadith => _ar ? 'الحديث' : 'Hadith';
  String get adhkar_roleWording => _ar ? 'نص الذكر' : 'Wording';
  String get adhkar_roleVirtue => _ar ? 'الفضل' : 'Virtue';
  String get adhkar_roleVerse => _ar ? 'الآية' : 'Verse';
  String get adhkar_hadithMissing => _ar
      ? 'نص هذا الحديث غير متاح الآن.'
      : 'The text of this hadith is not available right now.';
  String get adhkar_copy => _ar ? 'نسخ' : 'Copy';
  String get adhkar_copied => _ar ? 'تم النسخ' : 'Copied';
  String get adhkar_save => _ar ? 'حفظ' : 'Save';
  String get adhkar_saved => _ar ? 'محفوظ' : 'Saved';
  String adhkar_position(String position, String total) =>
      _ar ? '$position من $total' : '$position of $total';
  String adhkar_times(String count) => _ar ? '$count مرة' : '$count times';
  String get common_loading => _ar ? 'جارٍ التحميل' : 'Loading';
  String get common_retry => _ar ? 'إعادة المحاولة' : 'Try again';
  String get common_undo => _ar ? 'تراجع' : 'Undo';
  String get common_close => _ar ? 'إغلاق' : 'Close';
  String get common_cancel => _ar ? 'إلغاء' : 'Cancel';
  String get common_back => _ar ? 'رجوع' : 'Back';
  String get common_search => _ar ? 'بحث' : 'Search';
  String get common_clear => _ar ? 'مسح' : 'Clear';
  String get common_more => _ar ? 'المزيد' : 'More';
  String get common_increase => _ar ? 'زيادة' : 'Increase';
  String get common_decrease => _ar ? 'تقليل' : 'Decrease';
  String get tab_today => _ar ? 'اليوم' : 'Today';
  String get tab_mushaf => _ar ? 'المصحف' : 'Mushaf';
  String get tab_adhkar => _ar ? 'الأذكار' : 'Adhkar';
  String get tab_hadith => _ar ? 'الحديث' : 'Hadith';
  String get tab_sections => _ar ? 'الأقسام' : 'Sections';
  String get theme_automatic => _ar ? 'تلقائي' : 'Automatic';
  String get theme_light => _ar ? 'فاتح' : 'Light';
  String get theme_dark => _ar ? 'داكن' : 'Dark';
  String get theme_sepia => _ar ? 'ورقي' : 'Sepia';
  String get mushaf_paper_automatic => _ar ? 'تلقائي' : 'Automatic';
}
