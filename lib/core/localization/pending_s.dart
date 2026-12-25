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

  String head_juz(String juz) => _ar ? 'الجزء $juz' : 'Juz $juz';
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
  String prayer_nextAt(String prayer, String time, String after) =>
      _ar ? '$prayer $time، $after' : '$prayer $time, $after';
  String prayer_nextIn(String prayer, String after) =>
      _ar ? '$prayer $after' : '$prayer $after';
  String prayer_nextInPlace(String prayer, String place, String after) =>
      _ar ? '$prayer في $place $after' : '$prayer in $place $after';
  String prayer_fajrEnds(String time, String after) =>
      _ar ? 'ينتهي وقت الفجر $time، $after' : 'Fajr ends $time, $after';
  String prayer_begins(String prayer, String time, String after) =>
      _ar ? 'يدخل وقت $prayer $time، $after' : '$prayer begins $time, $after';
  String prayer_then(String prayer, String time) =>
      _ar ? 'الصلاة التالية $prayer $time' : 'Next prayer $prayer $time';
  String get prayer_fajrTomorrow => _ar ? 'الفجر غدًا' : 'Fajr tomorrow';
  String prayer_after(String span) => _ar ? 'بعد $span' : 'in $span';
  String get times_title => _ar ? 'المواقيت' : 'Prayer times';
  String get times_monthButton =>
      _ar ? 'مواقيت الشهر' : 'Month of prayer times';
  String get times_dayGroup => _ar ? 'اليوم المعروض' : 'Day shown';
  String get times_fajrEnd => _ar ? 'نهاية وقت الفجر' : 'End of Fajr';
  String times_now(String prayer) => _ar ? '$prayer الآن' : '$prayer now';
  String times_fajrAbout(String time) =>
      _ar ? 'الفجر غدًا نحو $time' : 'Fajr tomorrow, about $time';
  String get times_loadFailed =>
      _ar ? 'تعذّر تحميل المواقيت' : 'Prayer times could not load';
  String get times_loadFailedOffline => _ar
      ? 'تعذّر تحميل المواقيت لعدم الاتصال بالإنترنت'
      : 'Prayer times could not load without internet';
  String times_staleTitle(String place) => _ar
      ? 'مواقيت $place، قبل تغيّر الموقع'
      : 'Times for $place, before the location changed';
  String times_stalePlace(String place) =>
      _ar ? '$place، قبل تغيّر الموقع' : '$place, before the location changed';
  String get times_staleUnknown =>
      _ar ? 'مواقيت آخر موقع محفوظ' : 'Times for the last saved location';
  String get times_staleBody => _ar
      ? 'تعذّر تحميل مواقيت الموقع الجديد لعدم الاتصال بالإنترنت. التنبيهات تتبع هذه المواقيت إلى حين التحديث.'
      : 'The new location’s times could not load without internet. Alerts follow these times until they update.';
  String get times_staleBodyFailed => _ar
      ? 'تعذّر تحميل مواقيت الموقع الجديد. التنبيهات تتبع هذه المواقيت إلى حين التحديث.'
      : 'The new location’s times could not load. Alerts follow these times until they update.';
  String get times_staleLoading => _ar
      ? 'جارٍ تحميل مواقيت الموقع الجديد. التنبيهات تتبع هذه المواقيت إلى حين التحديث.'
      : 'Loading the new location’s times. Alerts follow these times until they update.';
  String get times_staleMethod => _ar
      ? 'المواقيت بالطريقة السابقة إلى حين التحديث'
      : 'Times by the previous method until they update';
  String get times_blockedTitle => _ar
      ? 'الإشعارات غير مسموحة في الهاتف'
      : 'Notifications are not allowed on this phone';
  String get times_blockedBody => _ar
      ? 'لا يصل أذان ولا تذكير. المواقيت صحيحة، واختيارات التنبيه محفوظة.'
      : 'No adhan or reminder arrives. The times are correct and the alert choices are kept.';
  String get times_allow => _ar ? 'السماح بالإشعارات' : 'Allow notifications';
  String get times_statusUnknown => _ar
      ? 'تعذّر التحقق من حالة التنبيهات'
      : 'The alert status could not be checked';
  String get times_exactDenied => _ar
      ? 'قد يتأخر الأذان: المنبهات الدقيقة غير مسموحة'
      : 'The adhan may be late: exact alarms are not allowed';
  String get times_fix => _ar ? 'حالة التنبيهات' : 'Alert status';
  String get times_needLocation =>
      _ar ? 'المواقيت تحتاج إلى موقع' : 'Prayer times need a location';
  String get times_needLocationBody => _ar
      ? 'يُستخدم الموقع لحساب المواقيت واتجاه القبلة ومعرفة اسم المدينة، ويُرسل مقرّبًا إلى نحو كيلومتر. المصحف والأذكار والأحاديث المحفوظة تعمل بلا موقع.'
      : 'The location is used for the prayer times, the qibla and the city name, and is sent rounded to about a kilometre. The mushaf, adhkar and saved hadith work without it.';
  String get times_qibla => _ar ? 'القبلة' : 'Qibla';
  String get alert_adhan => _ar ? 'أذان' : 'Adhan';
  String get alert_tone => _ar ? 'نغمة' : 'Tone';
  String get alert_vibrate => _ar ? 'اهتزاز' : 'Vibrate';
  String get alert_silent => _ar ? 'بلا صوت' : 'Silent';
  String get alert_off => _ar ? 'بلا تنبيه' : 'No alert';
  String get alert_undelivered => _ar ? 'لا يصل' : 'Not delivered';
  String alert_title(String prayer) => _ar ? 'تنبيه $prayer' : '$prayer alert';
  String get alert_fridayReach => _ar
      ? 'يشمل هذا الاختيار صلاة الظهر كل يوم'
      : 'This choice also covers Dhuhr on every day';
  String alert_momentReminder(String time) =>
      _ar ? 'التذكير $time' : 'Reminder $time';
  String get alert_atTime => _ar ? 'تنبيه وقت الصلاة' : 'Prayer-time alert';
  String alert_atTimeOn(String prayer) =>
      _ar ? 'عند دخول وقت $prayer' : 'When $prayer begins';
  String alert_atTimeOff(String prayer) => _ar
      ? 'لا أذان ولا تذكير لصلاة $prayer'
      : 'No adhan or reminder for $prayer';
  String get alert_soundGroup => _ar ? 'الصوت' : 'Sound';
  String get alert_fajrAdhan => _ar ? 'أذان الفجر' : 'Fajr adhan';
  String get alert_adhanClip => _ar ? 'مقطع من الأذان' : 'Adhan clip';
  String get alert_toneBody =>
      _ar ? 'نغمة الإشعارات في الهاتف' : 'The phone’s notification tone';
  String get alert_silentBody =>
      _ar ? 'يظهر الإشعار دون صوت' : 'The notification appears without sound';
  String get alert_previewing => _ar ? 'معاينة الآن' : 'Previewing';
  String alert_preview(String sound) =>
      _ar ? 'معاينة: $sound' : 'Preview: $sound';
  String get alert_previewStop => _ar ? 'إيقاف المعاينة' : 'Stop the preview';
  String get alert_previewFailed =>
      _ar ? 'تعذّر تشغيل المعاينة' : 'The preview could not play';
  String get alert_inSilent =>
      _ar ? 'يرن حتى في الوضع الصامت' : 'Ring even in silent mode';
  String get alert_inSilentBody => _ar
      ? 'بصوت المنبّه، فقد يرن في اجتماع أو في المسجد رغم «عدم الإزعاج».'
      : 'Uses the alarm volume, so it may ring through Do Not Disturb, in a meeting or at the mosque.';
  String get alert_adhanOnly =>
      _ar ? 'متاح مع الأذان فقط' : 'Available with the adhan only';
  String get alert_reminder =>
      _ar ? 'تذكير قبل الصلاة' : 'Reminder before prayer';
  String alert_reminderAt(String prayer, String minutes, String time) => _ar
      ? 'قبل $prayer $minutes، عند $time'
      : '$minutes before; the reminder arrives at $time';
  String alert_reminderBefore(String prayer, String minutes) =>
      _ar ? 'قبل $prayer $minutes' : '$minutes before $prayer';
  String alert_chip(String minutes) =>
      _ar ? 'قبل الصلاة $minutes' : '$minutes before prayer';
  String get alert_other => _ar ? 'أخرى' : 'Other';
  String get alert_otherRange =>
      _ar ? 'من دقيقة إلى ٦٠ دقيقة' : 'From 1 to 60 minutes';
  String get alert_less => _ar ? 'دقيقة أقل' : 'One minute less';
  String get alert_more => _ar ? 'دقيقة أكثر' : 'One minute more';
  String get alert_reminderSound => _ar ? 'صوت التذكير' : 'Reminder sound';
  String get alert_applyAll =>
      _ar ? 'تطبيق على كل الصلوات' : 'Apply to all prayers';
  String get alert_appliedAll =>
      _ar ? 'طُبِّق على كل الصلوات' : 'Applied to all prayers';
  String get alert_restOff => _ar
      ? 'بقية الخيارات متوقفة مع التنبيه'
      : 'The other options are off with the alert';
  String get alert_restOffBody => _ar
      ? 'الاختيارات محفوظة، وتعود كما كانت عند تفعيله.'
      : 'The choices are kept and return when it is turned on.';
  String month_notLoaded(String month) => _ar
      ? 'تعذّر تحميل $month لعدم الاتصال بالإنترنت'
      : '$month could not load without internet';
  String month_notLoadedOther(String month) =>
      _ar ? 'تعذّر تحميل $month' : '$month could not load';
  String month_and(String a, String b) => _ar ? '$a و$b' : '$a and $b';
  String get place_title => _ar ? 'الموقع' : 'Location';
  String get place_uses => _ar
      ? 'المواقيت والقبلة محسوبتان لهذا الموقع'
      : 'Prayer times and qibla are calculated for this location';
  String get place_current => _ar ? 'الموقع الحالي' : 'Current location';
  String get place_byHand => _ar ? 'مدينة مختارة' : 'Chosen city';
  String get place_none => _ar ? 'لا موقع محفوظ' : 'No saved location';
  String get place_update => _ar ? 'تحديث الموقع' : 'Update location';
  String get place_find => _ar ? 'تحديد الموقع' : 'Use current location';
  String get place_enable => _ar ? 'تفعيل الموقع' : 'Turn on location';
  String get place_openSettings => _ar ? 'فتح الإعدادات' : 'Open settings';
  String get place_openPhoneSettings =>
      _ar ? 'فتح إعدادات الهاتف' : 'Open phone settings';
  String get place_choose => _ar ? 'اختيار مدينة' : 'Choose a city';
  String get place_finding =>
      _ar ? 'جارٍ تحديد الموقع' : 'Finding the location';
  String get place_notFound =>
      _ar ? 'تعذّر تحديد الموقع' : 'The location could not be found';
  String get place_notFoundKept => _ar
      ? 'تعذّر تحديد الموقع. بقي الموقع المحفوظ كما هو.'
      : 'Location not found. The saved one is unchanged.';
  String get place_denied =>
      _ar ? 'الوصول إلى الموقع متوقف' : 'Location access is off';
  String get place_blocked =>
      _ar ? 'الوصول إلى الموقع غير مسموح' : 'Location access is not allowed';
  String get place_serviceOff =>
      _ar ? 'خدمة الموقع متوقفة' : 'Location service is off';
  String get place_method => _ar ? 'حساب المواقيت' : 'Calculation method';
  String place_methodAuto(String method) =>
      _ar ? '$method، تلقائي' : '$method, automatic';
  String get place_privacy => _ar
      ? 'يُرسل موقع مقرّب إلى نحو كيلومتر إلى خدمة المواقيت وخدمة أسماء المدن.'
      : 'An approximate location is sent to the prayer-times and city-name services.';
  String get city_search => _ar ? 'البحث عن مدينة' : 'Search for a city';
  String get city_privacy => _ar
      ? 'تُرسل إحداثيات المدينة وحدها، لا موقع الهاتف.'
      : 'Only the city coordinates are sent, not the device location.';
  String get city_country => _ar ? 'الدولة' : 'Country';
  String get city_none => _ar
      ? 'لا توجد مدينة بهذا الاسم. تكفي أقرب مدينة كبيرة.'
      : 'No city with this name. The nearest large city is enough.';
  String get city_offline => _ar
      ? 'تظهر المواقيت عند توفّر الاتصال.'
      : 'The times appear when there is a connection.';
  String get city_current => _ar ? 'المدينة الحالية' : 'Current city';
  String get city_failed =>
      _ar ? 'تعذّر حفظ المدينة' : 'The city could not be saved';
  String get reader_tafsir => _ar ? 'التفسير' : 'Tafsir';
  String get reader_save => _ar ? 'حفظ' : 'Save';
  String get reader_index => _ar ? 'الفهرس' : 'Index';
  String get reader_player => _ar ? 'المشغّل' : 'Player';
  String get reader_hint => _ar
      ? 'الضغط مطوّلًا على الآية لمعناها'
      : 'A long press on an ayah shows its meaning';
  String get reader_tafsirSource => _ar
      ? 'المصدر: التفسير الميسر، مجمع الملك فهد'
      : 'Source: al-Tafsir al-Muyassar, King Fahd Complex';
  String get reader_stay => _ar ? 'البقاء هنا' : 'Stay here';
  String get reader_listenPage =>
      _ar ? 'استماع إلى الصفحة كاملة' : 'Listen to the whole page';
  String get reader_tafsirMissing => _ar
      ? 'تفسير هذه الصفحة غير محفوظ على الهاتف'
      : 'The tafsir of this page is not stored on the device';
  String get reader_tafsirOffline => _ar
      ? 'لا يوجد اتصال بالإنترنت. يُحمَّل التفسير مرة واحدة، ثم يبقى على الهاتف. القراءة والفواصل تعمل دون اتصال.'
      : 'No internet connection. The tafsir loads once, then stays on the device. Reading and markers work offline.';
  String get reader_tafsirFailed =>
      _ar ? 'تعذّر تحميل التفسير' : 'The tafsir could not load';
  String get reader_tafsirServer =>
      _ar ? 'الخادم لا يستجيب الآن.' : 'The server is not answering right now.';
  String reader_pageFailed(String page) =>
      _ar ? 'تعذّر فتح الصفحة $page' : 'Page $page could not open';
  String get reader_pageFailedBody => _ar
      ? 'تعذّرت قراءة ملف الصفحة على هذا الهاتف. بقية الصفحات مفتوحة.'
      : 'The page file could not be read on this device. The other pages are open.';
  String reader_pageFailedMarker(String name) => _ar
      ? 'تعذّرت قراءة ملف الصفحة على هذا الهاتف. فاصل $name في مكانه، وبقية الصفحات مفتوحة.'
      : 'The page file could not be read on this device. The $name marker is in place and the other pages are open.';
  String get reader_options => _ar ? 'خيارات الاستماع' : 'Listening options';
  String reader_place(String surah, String juz) =>
      _ar ? 'سورة $surah، الجزء $juz' : 'Surah $surah, juz $juz';
  String reader_pageHizb(String page, String hizb) =>
      _ar ? 'صفحة $page، الحزب $hizb' : 'Page $page, hizb $hizb';
  String reader_placeWide(String surah, String page, String juz, String hizb) =>
      _ar
      ? 'سورة $surah، صفحة $page، الجزء $juz، الحزب $hizb'
      : 'Surah $surah, page $page, juz $juz, hizb $hizb';
  String reader_hizb(String hizb) => _ar ? 'الحزب $hizb' : 'Hizb $hizb';
  String reader_ayah(String ayah) => _ar ? 'الآية $ayah' : 'Ayah $ayah';
  String reader_ayahOf(String ayah, String count) =>
      _ar ? 'الآية $ayah من $count' : 'Ayah $ayah of $count';
  String reader_basmala(String surah) =>
      _ar ? 'البسملة، سورة $surah' : 'Basmala, Surah $surah';
  String get reader_audioLoading =>
      _ar ? 'تجهيز التلاوة' : 'Preparing the recitation';
  String reader_audioFailed(String ayah) =>
      _ar ? 'تعذّر تشغيل الآية $ayah' : 'Ayah $ayah could not play';
  String get reader_audioOffline => _ar
      ? 'هذه الآية غير محفوظة على الهاتف، ولا يوجد اتصال بالإنترنت'
      : 'This ayah is not stored on the device, and there is no internet connection';
  String get reader_pause => _ar ? 'إيقاف مؤقت' : 'Pause';
  String get reader_resume => _ar ? 'متابعة الاستماع' : 'Resume listening';
  String reader_placed(String name, String ayah, String surah) => _ar
      ? 'وُضع فاصل $name عند الآية $ayah من سورة $surah'
      : 'The $name marker was placed at ayah $ayah of $surah';
  String reader_moved(String name, String ayah, String surah) => _ar
      ? 'نُقل فاصل $name إلى الآية $ayah من سورة $surah'
      : 'The $name marker was moved to ayah $ayah of $surah';
  String reader_unplaced(String name, String ayah, String surah) => _ar
      ? 'أُزيل فاصل $name من الآية $ayah من سورة $surah'
      : 'The $name marker was removed from ayah $ayah of $surah';
  String reader_saved(String ayah, String surah) => _ar
      ? 'حُفظت الآية $ayah من سورة $surah'
      : 'Ayah $ayah of $surah was saved';
  String reader_unsaved(String ayah, String surah) => _ar
      ? 'أُزيلت الآية $ayah من سورة $surah من الآيات المحفوظة'
      : 'Ayah $ayah of $surah was removed from the saved ayat';
  String get reader_writeFailed => _ar
      ? 'تعذّر الحفظ، والموضع السابق كما هو'
      : 'Could not save, and the old place is kept';
  String get reader_downloadHint => _ar
      ? 'تنزيل السورة يتيح الاستماع دون اتصال'
      : 'Downloading the surah lets it play offline';
  String get reader_download => _ar ? 'تنزيل' : 'Download';
  String get reader_share => _ar ? 'مشاركة' : 'Share';
  String get reader_copy => _ar ? 'نسخ' : 'Copy';
  String get reader_copiedShort => _ar ? 'نُسخت' : 'Copied';
  String reader_copied(String ayah, String surah) => _ar
      ? 'نُسخت الآية $ayah من سورة $surah'
      : 'Ayah $ayah of $surah was copied';
  String reader_marker(String name) => _ar ? 'فاصل $name' : '$name marker';
  String get reader_nowRecited => _ar ? 'تُتلى الآن' : 'Being recited now';
  String get reader_pageMarker =>
      _ar ? 'فاصل في هذه الصفحة' : 'Marker on this page';
  String reader_pageMarkerOn(String names) => _ar
      ? 'فاصل في هذه الصفحة، فيها $names'
      : 'Marker on this page, it has $names';
  String get reader_clearAyah =>
      _ar ? 'إلغاء تحديد الآية' : 'Clear the selected ayah';
  String get reader_closeTafsir => _ar ? 'إغلاق التفسير' : 'Close the tafsir';
  String get reader_previousAyah => _ar ? 'الآية السابقة' : 'Previous ayah';
  String get reader_nextAyah => _ar ? 'الآية التالية' : 'Next ayah';
  String get reader_openIndex => _ar ? 'فتح الفهرس' : 'Open the index';
  String get reader_moreLabel =>
      _ar ? 'المزيد، مشاركة ونسخ' : 'More, share and copy';
  String get alert_reminderTime => _ar ? 'وقت التذكير' : 'Reminder time';
  String get alert_blockedNote => _ar
      ? 'الإشعارات غير مسموحة في الهاتف'
      : 'Notifications are not allowed on this phone';
  String get adhkar_startSet => _ar ? 'بدء الأذكار' : 'Start the adhkar';
  String get adhkar_continueSet =>
      _ar ? 'متابعة الأذكار' : 'Continue the adhkar';
  String adhkar_nowWith(String what) =>
      _ar ? 'وقتها الآن، $what' : 'Now, $what';
  String adhkar_from(String prayer) => _ar ? 'من $prayer' : 'From $prayer';
  String adhkar_dhikrPlace(String position, String total) =>
      _ar ? 'الذكر $position من $total' : 'Dhikr $position of $total';
  String adhkar_duaPlace(String position, String total) =>
      _ar ? 'الدعاء $position من $total' : 'Du\'a $position of $total';
  String adhkar_dua(String position) =>
      _ar ? 'الدعاء $position' : 'Du\'a $position';
  String adhkar_of(String total) => _ar ? 'من $total' : 'of $total';
  String get adhkar_noLocation => _ar
      ? 'الموقع غير محدّد، فلا تظهر المواقيت. كل الأذكار متاحة.'
      : 'The location is not set, so times are not shown. All adhkar are available.';
  String get adhkar_setLocation => _ar ? 'تحديد الموقع' : 'Set location';
  String get adhkar_noTimes => _ar
      ? 'تعذّر تحميل المواقيت. كل الأذكار متاحة.'
      : 'Prayer times could not load. All adhkar are available.';
  String get adhkar_unreadable =>
      _ar ? 'تعذّر فتح الأذكار.' : 'The adhkar could not be opened.';
  String get adhkar_savedTitle => _ar ? 'الأذكار المحفوظة' : 'Saved adhkar';
  String get adhkar_savedEmpty =>
      _ar ? 'لا أذكار محفوظة بعد' : 'No saved adhkar';
  String get adhkar_savedHint => _ar
      ? 'زر «حفظ» بجانب كل ذكر ودعاء يضيفه إلى هذه القائمة، والأحدث أولًا.'
      : 'The Save button beside each dhikr and du\'a adds it to this list, newest first.';
  String get adhkar_removed =>
      _ar ? 'أُزيل الذكر من الأذكار المحفوظة' : 'Removed from saved adhkar';
  String adhkar_removeSaved(String title) => _ar
      ? 'إزالة $title من الأذكار المحفوظة'
      : 'Remove $title from saved adhkar';
  String adhkar_next(String title, String times) =>
      _ar ? 'التالي: $title، $times' : 'Next: $title, $times';
  String get adhkar_undoCount =>
      _ar ? 'التراجع عن آخر عدّ' : 'Undo the last count';
  String get adhkar_saveDhikr => _ar ? 'حفظ الذكر' : 'Save the dhikr';
  String adhkar_completeAfter(String total) =>
      _ar ? '$total تمّ' : '$total, complete';
  String adhkar_virtueFrom(String source) =>
      _ar ? 'الفضل، $source' : 'Virtue, $source';
  String get adhkar_oneLeft =>
      _ar ? 'بقي ذكر لم يكتمل عدّه' : 'One dhikr is not fully counted';
  String get adhkar_twoLeft =>
      _ar ? 'بقي ذكران لم يكتمل عدّهما' : 'Two dhikr are not fully counted';
  String adhkar_someLeft(String dhikr) =>
      _ar ? 'بقيت $dhikr لم يكتمل عدّها' : '$dhikr are not fully counted';
  String adhkar_nextTime(String prayer, String time) => _ar
      ? 'يحين وقتها التالي بعد صلاة $prayer، $time.'
      : 'Its next time is after the $prayer prayer, $time.';
  String adhkar_startNamed(String set) => _ar ? 'بدء $set' : 'Start $set';
  String adhkar_countIn(String set) => _ar ? 'العدّ في $set' : 'Count in $set';
  String get adhkar_vibration => _ar ? 'الاهتزاز' : 'Vibration';
  String get adhkar_vibrationBody => _ar
      ? 'خفيف مع كل عدّ، وأقوى عند الاكتمال'
      : 'Light on each count, stronger when complete';
  String get adhkar_clearsCounts =>
      _ar ? 'يمسح العدّ في هذه الأذكار' : 'Clears the counts in this set';
  String adhkar_sizeStep(String step, String total) =>
      _ar ? 'الحجم $step من $total' : 'Size $step of $total';
  String get adhkar_copyDhikr => _ar ? 'نسخ الذكر' : 'Copy the dhikr';
  String get adhkar_needsInternet => _ar
      ? 'قراءة الحديث كاملًا تحتاج إلى اتصال بالإنترنت، إلا في الكتب المنزّلة.'
      : 'Reading the full hadith needs an internet connection, except in downloaded books.';
  String get adhkar_hadithOffline => _ar
      ? 'تعذّر فتح الحديث لعدم الاتصال بالإنترنت.'
      : 'The hadith could not be opened: no internet connection.';
  String get adhkar_previous => _ar ? 'السابق' : 'Previous';
  String get adhkar_following => _ar ? 'التالي' : 'Next';
  String hadith_join(String first, String second) =>
      _ar ? '$first، $second' : '$first, $second';
  String hadith_countInBook(String hadith, String books) =>
      _ar ? '$hadith في $books' : '$hadith in $books';
  String get hadith_downloaded => _ar ? 'منزّل' : 'downloaded';
  String hadith_percent(String value) => _ar ? '$value٪' : '$value%';
  String hadith_downloading(String percent) =>
      _ar ? 'جارٍ التنزيل، $percent' : 'Downloading, $percent';
  String get hadith_downloadStarting =>
      _ar ? 'يبدأ التنزيل' : 'The download is starting';
  String get hadith_downloadFailed =>
      _ar ? 'لم يكتمل التنزيل' : 'Download did not finish';
  String hadith_kitabNamed(String name) => _ar ? 'كتاب $name' : '$name';
  String hadith_one(String number) => _ar ? 'الحديث $number' : 'Hadith $number';
  String hadith_oneInline(String number) =>
      _ar ? 'الحديث $number' : 'hadith $number';
  String hadith_several(String numbers) =>
      _ar ? 'الأحاديث $numbers' : 'Hadith $numbers';
  String get hadith_continue => _ar ? 'متابعة القراءة' : 'Continue reading';
  String hadith_lastPlace(String number) =>
      _ar ? 'آخر موضع: الحديث $number' : 'Last place: hadith $number';
  String hadith_continueFrom(String number) => _ar
      ? 'متابعة القراءة من الحديث $number'
      : 'Continue reading from hadith $number';
  String hadith_startFrom(String number) =>
      _ar ? 'القراءة من الحديث $number' : 'Read from hadith $number';
  String get hadith_jumpField =>
      _ar ? 'اسم كتاب أو رقم حديث' : 'Book name or hadith number';
  String get hadith_jumpNoMatch => _ar
      ? 'لا كتاب بهذا الاسم ولا حديث بهذا الرقم'
      : 'No book with this name and no hadith with this number';
  String get hadith_onDevice =>
      _ar ? 'منزّل على هذا الهاتف' : 'Downloaded on this device';
  String get hadith_cancelDownload =>
      _ar ? 'إلغاء التنزيل' : 'Cancel the download';
  String get hadith_textsUnavailable =>
      _ar ? 'النصوص غير متاحة الآن' : 'The texts are not available now';
  String get hadith_offlineNotDownloaded => _ar
      ? 'لا يوجد اتصال بالإنترنت، وهذا الكتاب غير منزّل على هذا الهاتف.'
      : 'No internet connection, and this book is not downloaded on this device.';
  String get hadith_availableNow => _ar ? 'المتاح الآن' : 'Available now';
  String get hadith_openedBefore =>
      _ar ? 'ما سبق فتحه من نصوصه' : 'The texts already opened';
  String hadith_wholeBook(String count) =>
      _ar ? 'منزّل كاملًا، $count' : 'Fully downloaded, $count';
  String hadith_contentsOf(String book) =>
      _ar ? 'محتويات $book' : 'Contents of $book';
  String get hadith_contentsHint => _ar
      ? 'أسماء الكتب وأعداد أحاديثها'
      : 'Book names and their hadith counts';
  String get hadith_saved => _ar ? 'الأحاديث المحفوظة' : 'Saved hadith';
  String get hadith_contents => _ar ? 'المحتويات' : 'Contents';
  String get hadith_textSize => _ar ? 'حجم النص' : 'Text size';
  String hadith_kitabLine(String book, String number, String count) =>
      _ar ? '$book، الكتاب $number، $count' : '$book, book $number, $count';
  String hadith_shownOf(String shown, String total) =>
      _ar ? '$shown من $total' : '$shown of $total';
  String get hadith_loadFailed =>
      _ar ? 'تعذّر تحميل النصوص' : 'The texts could not be loaded';
  String hadith_loadStopped(String number) => _ar
      ? 'توقّف التحميل بعد الحديث $number'
      : 'Loading stopped after hadith $number';
  String hadith_loadStoppedBefore(String number) => _ar
      ? 'توقّف التحميل قبل الحديث $number'
      : 'Loading stopped before hadith $number';
  String get hadith_loadKept => _ar
      ? 'كل ما سبق تحميله متاح للقراءة، وموضع القراءة محفوظ.'
      : 'Everything already loaded can be read, and the reading place is kept.';
  String hadith_bookEnd(String book) => _ar ? 'نهاية $book' : 'End of $book';
  String get hadith_textMissing => _ar
      ? 'نص هذا الحديث غير متوفر في المصدر'
      : 'The text of this hadith is not in the source';
  String get hadith_filterEmpty =>
      _ar ? 'لا أحاديث بهذه التصفية' : 'No hadith with this filter';
  String get hadith_clearFilter => _ar ? 'مسح التصفية' : 'Clear the filter';
  String get hadith_filter => _ar ? 'تصفية' : 'Filter';
  String get hadith_grade => _ar ? 'الدرجة' : 'Grade';
  String get hadith_kitab => _ar ? 'الكتاب' : 'Book';
  String get hadith_allKutub => _ar ? 'كل الكتب' : 'All books';
  String get hadith_kitabField =>
      _ar ? 'اسم الكتاب أو رقمه' : 'Book name or number';
  String get hadith_noKitab =>
      _ar ? 'لا كتاب بهذا الاسم' : 'No book with this name';
  String get hadith_gradeAll => _ar ? 'الكل' : 'All';
  String get hadith_gradeSahih => _ar ? 'صحيح' : 'Sound';
  String get hadith_gradeHasan => _ar ? 'حسن' : 'Good';
  String get hadith_gradeDaeef => _ar ? 'ضعيف' : 'Weak';
  String hadith_inKitab(String hadith, String kitab) =>
      _ar ? '$hadith في $kitab' : '$hadith in $kitab';
  String hadith_kitabNumbered(String number, String name) =>
      _ar ? '$number. $name' : '$number. $name';
  String hadith_positionLine(String book, String index, String count) =>
      _ar ? '$book، $index من $count' : '$book, $index of $count';
  String hadith_position(String index, String count, String kitab) => _ar
      ? 'الحديث $index من $count في $kitab'
      : 'Hadith $index of $count in $kitab';
  String get hadith_bookContents => _ar ? 'محتويات الكتاب' : 'Book contents';
  String get hadith_translation => _ar ? 'الترجمة' : 'Translation';
  String get hadith_translationTitle =>
      _ar ? 'الترجمة الإنجليزية' : 'English translation';
  String get hadith_hideTranslation =>
      _ar ? 'إخفاء الترجمة' : 'Hide the translation';
  String get hadith_noTranslation =>
      _ar ? 'لا ترجمة لهذا الحديث' : 'No translation for this hadith';
  String get hadith_save => _ar ? 'حفظ' : 'Save';
  String get hadith_savedWord => _ar ? 'محفوظ' : 'Saved';
  String get hadith_copy => _ar ? 'نسخ' : 'Copy';
  String get hadith_share => _ar ? 'مشاركة' : 'Share';
  String get hadith_saveFailed =>
      _ar ? 'تعذّر حفظ الحديث' : 'The hadith could not be saved';
  String get hadith_removeFailed => _ar
      ? 'تعذّرت إزالة الحديث من المحفوظات'
      : 'The hadith could not be removed from the saved ones';
  String get hadith_copied => _ar ? 'نُسخ نص الحديث' : 'Hadith text copied';
  String get hadith_shareFailed =>
      _ar ? 'تعذّر فتح نافذة المشاركة' : 'The share window could not be opened';
  String get hadith_previous => _ar ? 'السابق' : 'Previous';
  String get hadith_next => _ar ? 'التالي' : 'Next';
  String hadith_previousLabel(String number) =>
      _ar ? 'السابق، الحديث $number' : 'Previous, hadith $number';
  String hadith_nextLabel(String number) =>
      _ar ? 'التالي، الحديث $number' : 'Next, hadith $number';
  String hadith_previousKitab(String kitab, String number) => _ar
      ? 'السابق: $kitab، الحديث $number'
      : 'Previous: $kitab, hadith $number';
  String hadith_nextKitab(String kitab, String number) =>
      _ar ? 'التالي: $kitab، الحديث $number' : 'Next: $kitab, hadith $number';
  String hadith_oneFailed(String number) =>
      _ar ? 'تعذّر تحميل الحديث $number' : 'Hadith $number could not be loaded';
  String get hadith_textUnavailable => _ar
      ? 'نص هذا الحديث غير متاح الآن'
      : 'The text of this hadith is not available now';
  String hadith_downloadTitle(String book) =>
      _ar ? 'تنزيل $book' : 'Download $book';
  String hadith_downloadIntro(String count) => _ar
      ? 'كل نصوص الكتاب وترجمتها الإنجليزية، $count، على هذا الهاتف.'
      : 'All its texts with the English translation, $count, on this device.';
  String get hadith_factOffline => _ar
      ? 'القراءة والبحث دون اتصال'
      : 'Reading and search without a connection';
  String get hadith_factOfflineMore =>
      _ar ? 'في كل ما في هذا الكتاب' : 'In everything this book holds';
  String get hadith_factSize =>
      _ar ? 'الحجم غير معروف قبل التنزيل' : 'Size unknown before the download';
  String get hadith_factSizeMore => _ar
      ? 'المساحة المستخدمة تظهر بعد اكتماله'
      : 'The space used shows when it is complete';
  String get hadith_factOpen =>
      _ar ? 'التنزيل يجري والتطبيق مفتوح' : 'It runs while the app is open';
  String get hadith_factOpenMore => _ar
      ? 'وإن انقطع، فإعادة المحاولة تُكمل ما بقي'
      : 'If it stops, trying again fetches the rest';
  String get hadith_factDelete =>
      _ar ? 'الحذف متاح في أي وقت' : 'It can be deleted at any time';
  String get hadith_factDeleteMore => _ar
      ? 'من التنزيلات والمساحة، في الإعدادات'
      : 'From downloads and storage, in settings';
  String get hadith_downloadBook => _ar ? 'تنزيل الكتاب' : 'Download the book';
  String get hadith_downloadNeedsNet => _ar
      ? 'يلزم اتصال بالإنترنت لبدء التنزيل'
      : 'An internet connection is needed to start the download';
  String get hadith_noSpace => _ar ? 'المساحة لا تكفي' : 'Not enough space';
  String hadith_downloadDone(String book) =>
      _ar ? 'اكتمل تنزيل $book' : '$book is downloaded';
  String hadith_removeSaved(String number) => _ar
      ? 'إزالة الحديث $number من الأحاديث المحفوظة'
      : 'Remove hadith $number from saved hadith';
  String hadith_removed(String number) => _ar
      ? 'أُزيل الحديث $number من الأحاديث المحفوظة'
      : 'Hadith $number removed from saved hadith';
  String get hadith_savedEmpty =>
      _ar ? 'لا أحاديث محفوظة بعد' : 'No saved hadith yet';
  String get hadith_savedEmptyMore => _ar
      ? 'زر «حفظ» أسفل نص كل حديث يضيفه إلى هذه القائمة، والمحفوظ يُقرأ دون اتصال.'
      : 'The "Save" button under each hadith adds it to this list, and saved ones open offline.';
  String get hadith_booksTitle => _ar ? 'كتب الحديث' : 'Hadith books';
  String get hadith_needsNet => _ar
      ? 'نص هذا الحديث يحتاج إلى اتصال'
      : 'The text of this hadith needs a connection';
  String get hadith_sizeSmallest => _ar ? 'أصغر' : 'Smallest';
  String get hadith_sizeSmall => _ar ? 'صغير' : 'Small';
  String get hadith_sizeMedium => _ar ? 'متوسط' : 'Medium';
  String get hadith_sizeLarge => _ar ? 'كبير' : 'Large';
  String get hadith_sizeLargest => _ar ? 'أكبر' : 'Largest';
  String get hadith_sizeNote => _ar
      ? 'يسري على نصوص الحديث وترجمتها.'
      : 'Applies to hadith texts and their translation.';
  String get adhkar_inWords3 => _ar ? 'ثلاث مرات' : 'Three times';
  String get adhkar_inWords7 => _ar ? 'سبع مرات' : 'Seven times';
  String get adhkar_inWords33 =>
      _ar ? 'ثلاثًا وثلاثين مرة' : 'Thirty-three times';
  String get adhkar_inWords34 =>
      _ar ? 'أربعًا وثلاثين مرة' : 'Thirty-four times';
  String get adhkar_inWords100 => _ar ? 'مئة مرة' : 'A hundred times';
  String today_dateTitle(String weekday, String hijri) =>
      _ar ? '$weekday، $hijri هـ' : '$weekday, $hijri AH';
  String today_datePlace(String date, String place) =>
      _ar ? '$date، $place' : '$date, $place';
  String today_openPlace(String text) =>
      _ar ? '$text، الموقع' : '$text, location';
  String get today_times => _ar ? 'المواقيت' : 'Prayer times';
  String get today_timesNeedPlace => _ar
      ? 'تظهر بعد تحديد الموقع أو اختيار مدينة'
      : 'Shown after finding the location or choosing a city';
  String get today_loadingTimes =>
      _ar ? 'جارٍ تحميل المواقيت' : 'Loading prayer times';
  String today_now(String prayer) => _ar ? 'الآن $prayer' : 'Now $prayer';
  String today_alertIs(String alert) =>
      _ar ? 'التنبيه $alert' : 'alert: $alert';
  String get today_notUpdatedOffline => _ar
      ? 'لم تُحدَّث لعدم الاتصال بالإنترنت'
      : 'Not updated: no internet connection';
  String get today_notUpdated => _ar ? 'لم تُحدَّث بعد' : 'Not updated yet';
  String get today_staleMethod => _ar
      ? 'مواقيت بحساب المواقيت السابقة'
      : 'Times by the previous calculation';
  String get today_offlineBody => _ar
      ? 'لا يوجد اتصال بالإنترنت. القراءة والأذكار متاحتان من دونه.'
      : 'No internet connection. Reading and adhkar work without it.';
  String get today_slowBody => _ar
      ? 'استغرق الخادم وقتًا طويلًا في الرد.'
      : 'The server took too long to respond.';
  String get today_blocked => _ar
      ? 'الإشعارات غير مسموحة، فلن يصل الأذان'
      : 'Notifications are not allowed, so the adhan will not arrive';
  String get today_allow => _ar ? 'السماح' : 'Allow';
  String get today_continue => _ar ? 'متابعة القراءة' : 'Continue reading';
  String get today_start => _ar ? 'بدء القراءة' : 'Start reading';
  String today_listenFrom(String ayah) =>
      _ar ? 'استماع من الآية $ayah' : 'Listen from ayah $ayah';
  String today_listenSurah(String surah) =>
      _ar ? 'استماع إلى سورة $surah' : 'Listen to Surah $surah';
  String today_surahAyah(String surah, String ayah) =>
      _ar ? 'سورة $surah، الآية $ayah' : 'Surah $surah, ayah $ayah';
  String today_page(String page) => _ar ? 'صفحة $page' : 'Page $page';
  String today_leadPlace(String ayah, String page, String juz) => _ar
      ? 'الآية $ayah، صفحة $page، الجزء $juz'
      : 'Ayah $ayah, page $page, juz $juz';
  String today_startPlace(String ayat, String page) =>
      _ar ? '$ayat، صفحة $page' : '$ayat, page $page';
  String missed_name(String prayer) =>
      _ar ? 'لم يصل تنبيه $prayer' : 'The $prayer alert did not arrive';
  String missed_lateBy(String prayer, String minutes) => _ar
      ? 'تأخّر تنبيه $prayer $minutes'
      : 'The $prayer alert was $minutes late';
  String missed_due(String time) =>
      _ar ? 'كان موعده $time.' : 'It was due at $time.';
  String get missed_reason => _ar
      ? 'قد يكون النظام أوقف التطبيق أو أخّره.'
      : 'The system may have stopped or delayed the app.';
  String get missed_reasonXiaomi => _ar
      ? 'أوقف النظام التطبيق في الخلفية غالبًا. إعدادان في الهاتف يمنعان تكرار ذلك.'
      : 'The system most likely stopped the app in the background. Two settings on this phone prevent it.';
  String get missed_where => _ar
      ? 'تبيّن صفحة حالة التنبيهات ما يلزم تغييره.'
      : 'The alert status page shows what to change.';
  String get missed_fixNow => _ar ? 'إصلاح الآن' : 'Fix now';
  String get missed_later => _ar ? 'لاحقًا' : 'Later';
  String get upg_silentNow => _ar
      ? 'يتبع الأذان الآن وضع الهاتف الصامت.'
      : 'The adhan now follows the phone’s silent mode.';
  String marker_titleAyah(String place) =>
      _ar ? 'وضع فاصل عند $place' : 'Place a marker at $place';
  String marker_titlePage(String page) =>
      _ar ? 'وضع فاصل في صفحة $page' : 'Place a marker on page $page';
  String get marker_onThisAyah => _ar ? 'على هذه الآية' : 'On this ayah';
  String get marker_noPlace =>
      _ar ? 'بلا موضع في المصحف' : 'No place in the mushaf';
  String get marker_put => _ar ? 'وضع هنا' : 'Place here';
  String get marker_loadFailed =>
      _ar ? 'تعذّر تحميل الفواصل' : 'The markers could not load';
  String marker_removeNamed(String name) =>
      _ar ? 'إزالة فاصل $name' : 'Remove the $name marker';
  String marker_goTo(String place) =>
      _ar ? 'انتقال إلى $place' : 'Go to $place';
  String marker_moveNamed(String name, String place) =>
      _ar ? 'نقل فاصل $name إلى $place' : 'Move the $name marker to $place';
  String marker_putNamed(String name, String place) =>
      _ar ? 'وضع فاصل $name عند $place' : 'Place the $name marker at $place';
  String marker_movedDay(String page, String day) =>
      _ar ? 'صفحة $page، نُقل $day' : 'Page $page, moved $day';
  String marker_hereOnPage(String page) =>
      _ar ? 'صفحة $page، على هذه الآية' : 'Page $page, on this ayah';
  String get places_dayToday => _ar ? 'اليوم' : 'today';
  String get places_dayYesterday => _ar ? 'أمس' : 'yesterday';
  String places_dayOn(String date) => _ar ? 'في $date' : 'on $date';
  String places_dayAt(String day, String time) =>
      _ar ? '$day عند $time' : '$day at $time';
  String get places_howToPlace => _ar
      ? 'ضغطة مطوّلة على آية، ثم «فاصل»'
      : 'Long press an ayah, then Marker';
  String get places_nonePlaced => _ar
      ? 'ثلاثة فواصل، لم يوضع أي منها بعد.'
      : 'Three markers, none placed yet.';
  String get places_noneSaved =>
      _ar ? 'لا آيات محفوظة بعد.' : 'No saved ayat yet.';
  String get places_fromPage => _ar
      ? 'من الصفحة: ضغطة مطوّلة على آية، ثم'
      : 'From the page: a long press on an ayah, then';
  String get places_fasilMeans => _ar
      ? 'علامة باسمها، تُنقل مع القراءة'
      : 'A named mark that moves with the reading';
  String get places_saveMeans =>
      _ar ? 'تُضاف إلى الآيات المحفوظة' : 'Added to the saved ayat';
  String get places_loadFailed => _ar
      ? 'تعذّر عرض الفواصل والآيات المحفوظة'
      : 'The markers and saved ayat could not be shown';
  String get places_loadFailedBody => _ar
      ? 'لم يُحذف منها شيء، وهي باقية على الهاتف. وضع فاصل أو حفظ آية متوقّف إلى أن تُعرض من جديد.'
      : 'Nothing was deleted, and they are still on the device. Placing a marker or saving an ayah waits until they show again.';
  String places_renameNamed(String name) =>
      _ar ? 'تسمية فاصل $name' : 'Rename the $name marker';
  String get places_nameField => _ar ? 'اسم الفاصل' : 'Marker name';
  String places_emptyName(String name) => _ar
      ? 'الاسم الفارغ يعيد الاسم الأصلي «$name».'
      : 'An empty name restores the original name “$name”.';
  String get places_apply => _ar ? 'تطبيق' : 'Apply';
  String get places_notSaved => _ar
      ? 'تعذّر الحفظ، وبقي الموضع السابق كما هو.'
      : 'Could not save. The old place stays as it was.';
  String places_optionsOf(String name) =>
      _ar ? 'خيارات $name' : 'Options for $name';
  String get places_start => _ar ? 'بدء القراءة' : 'Start reading';
  String get places_mushafStart =>
      _ar ? 'أول المصحف' : 'The start of the mushaf';
  String places_pageJuz(String page, String juz) =>
      _ar ? 'صفحة $page، الجزء $juz' : 'Page $page, juz $juz';
  String places_pageOf(String place, String page) =>
      _ar ? '$place، صفحة $page' : '$place, page $page';
  String get index_current => _ar ? 'الحالية' : 'Current';
  String get index_field =>
      _ar ? 'رقم صفحة أو اسم سورة' : 'Page number or surah name';
  String get index_surahs => _ar ? 'السور' : 'Surahs';
  String get index_juz => _ar ? 'الأجزاء' : 'Juz';
  String index_stay(String page) =>
      _ar ? 'البقاء في صفحة $page' : 'Stay on page $page';
  String get index_range =>
      _ar ? 'أرقام الصفحات من ١ إلى ٦٠٤' : 'Page numbers run from 1 to 604';
  String get index_noSurah =>
      _ar ? 'لا سورة بهذا الاسم' : 'No surah with this name';
  String get index_searchQuran => _ar ? 'بحث في القرآن' : 'Search the Quran';
  String index_match(String surah, String page, String juz) =>
      _ar ? '$surah، صفحة $page، الجزء $juz' : '$surah, page $page, juz $juz';
  String get index_line => _ar ? 'الموضع في المصحف' : 'Place in the mushaf';
  String index_flag(String name, String page) =>
      _ar ? 'فاصل $name، صفحة $page' : '$name marker, page $page';
  String get index_sections => _ar ? 'أقسام المصحف' : 'Sections of the mushaf';
  String index_surahLine(String surah, String page) =>
      _ar ? '$surah، صفحة $page' : '$surah, page $page';
  String index_revealed(String place, String ayat) =>
      _ar ? '$place، $ayat' : '$place, $ayat';
  String get display_paperAuto =>
      _ar ? 'ورق المصحف: تلقائي' : 'Paper: automatic';
  String display_paperNamed(String name) =>
      _ar ? 'ورق المصحف: $name' : 'Paper: $name';
  String get display_paperAutoHint => _ar
      ? 'كريمي مع الفاتح، ليلي مع الداكن، سيبيا مع الورقي'
      : 'Cream with the light look, night with the dark look, sepia with the sepia look';
  String get display_brightness => _ar ? 'السطوع' : 'Brightness';
  String get display_page => _ar ? 'صفحة' : 'Page';
  String get display_scroll => _ar ? 'تمرير' : 'Scroll';
  String get display_onLongPress =>
      _ar ? 'عند الضغط مطوّلًا على الآية' : 'On a long press on an ayah';
  String get display_landscape => _ar
      ? 'الوضع الأفقي يعرض الصفحات بالتمرير دائمًا'
      : 'Landscape always shows the pages by scrolling';
  String mushafTab_place(String ayah, String count) => _ar
      ? 'موضع القراءة، الآية $ayah من $count'
      : 'Reading place, ayah $ayah of $count';
  String mushafTab_reciting(String ayah) =>
      _ar ? 'تُتلى الآن، الآية $ayah' : 'Being recited, ayah $ayah';
  String get mushafTab_failed =>
      _ar ? 'تعذّر عرض السور' : 'The surahs could not be shown';
  String get mushafTab_failedBody => _ar
      ? 'متابعة القراءة تفتح الصفحة كما هي.'
      : 'Continue reading still opens the page.';
  String get mushafTab_downloads =>
      _ar ? 'تنزيل التلاوات' : 'Recitation downloads';
  String mushafTab_play(String surah) =>
      _ar ? 'استماع سورة $surah' : 'Listen to Surah $surah';
  String mushafTab_openJuz(String juz) =>
      _ar ? 'عرض أرباع الجزء $juz' : 'Show the quarters of juz $juz';
  String get mushafTab_quarter => _ar ? 'ربع الحزب' : 'Quarter of the hizb';
  String get mushafTab_half => _ar ? 'نصف الحزب' : 'Half of the hizb';
  String get mushafTab_three =>
      _ar ? 'ثلاثة أرباع الحزب' : 'Three quarters of the hizb';
  String mushafTab_span(String first, String last, String page) =>
      _ar ? '$first إلى $last، صفحة $page' : '$first to $last, page $page';
  String mushafTab_here(String place) =>
      _ar ? 'موضع القراءة، $place' : 'Reading place, $place';
  String get common_settings => _ar ? 'الإعدادات' : 'Settings';
  String adhkar_dhikrAt(String position) =>
      _ar ? 'الذكر $position' : 'Dhikr $position';
  String today_weekday(String weekday) => _ar ? '$weekday،' : '$weekday,';
  String today_hijri(String date) => _ar ? '$date هـ' : '$date AH';
  String get hadith_intro => _ar ? 'المقدمة' : 'Introduction';
  String get setup_language => _ar ? 'اللغة' : 'Language';
  String get setup_languageBeside => _ar ? 'Language' : 'اللغة';
  String get setup_languageLead => _ar
      ? 'القرآن والمواقيت والأذكار والحديث في تطبيق واحد.'
      : 'Quran, prayer times, adhkar and hadith in one app.';
  String get setup_deviceLanguage => _ar ? 'لغة الهاتف' : 'Device language';
  String get setup_languageMenus =>
      _ar ? 'القوائم والإعدادات بالعربية' : 'Menus and settings in English';
  String get setup_languageNote => _ar
      ? 'اللغة والموقع والأذان تتغيّر لاحقًا من الإعدادات.'
      : 'Language, location and adhan can be changed later in Settings.';
  String get setup_continue => _ar ? 'متابعة' : 'Continue';
  String get setup_skip => _ar ? 'الدخول بلا إعداد' : 'Enter without setup';
  String get setup_locationLead => _ar
      ? 'لحساب المواقيت واتجاه القبلة.'
      : 'For prayer times and the qibla direction.';
  String get setup_sent => _ar ? 'ما يُرسل' : 'What is sent';
  String get setup_sentWhat => _ar
      ? 'الموقع مقرّبًا إلى نحو كيلومتر واحد، إلى خدمة المواقيت وخدمة أسماء المدن.'
      : 'The location rounded to about one kilometre, to the prayer times service and the city names service.';
  String get setup_notSent => _ar ? 'ما لا يُرسل' : 'What is not sent';
  String get setup_notSentWhat => _ar
      ? 'الموقع الدقيق. يبقى على الهاتف لاتجاه القبلة.'
      : 'The exact location. It stays on the device for the qibla direction.';
  String get setup_find => _ar ? 'تحديد الموقع' : 'Find location';
  String get setup_notNow => _ar ? 'ليس الآن' : 'Not now';
  String get setup_finding => _ar
      ? 'جارٍ تحديد الموقع، وقد يستغرق ذلك حتى ١٥ ثانية.'
      : 'Finding the location. This can take up to 15 seconds.';
  String get setup_findingNote => _ar
      ? 'يستمر البحث أثناء متابعة الإعداد.'
      : 'The search goes on while setup continues.';
  String get setup_city => _ar ? 'المدينة' : 'City';
  String get setup_times => _ar ? 'مواقيت اليوم' : 'Prayer times today';
  String get setup_placeDenied =>
      _ar ? 'لم يُسمح بالوصول إلى الموقع' : 'Location access is not allowed';
  String get setup_placeOff =>
      _ar ? 'خدمة الموقع متوقفة في الهاتف' : 'Location is off on this device';
  String get setup_placeNoFix => _ar
      ? 'تعذّر تحديد الموقع خلال ١٥ ثانية'
      : 'No location found in 15 seconds';
  String get setup_cityEnough => _ar
      ? 'اختيار مدينة يكفي للمواقيت والقبلة. المصحف والأذكار والحديث تعمل بلا موقع.'
      : 'A city is enough for the times and the qibla. The mushaf, adhkar and hadith work without a location.';
  String get setup_phoneSettings => _ar ? 'إعدادات الهاتف' : 'Device settings';
  String get setup_isFinding => _ar ? 'يُحدَّد الآن' : 'Finding';
  String get setup_isDenied => _ar ? 'غير مسموح' : 'Not allowed';
  String get setup_isSet => _ar ? 'محدَّد' : 'Set';
  String get setup_isNotSet => _ar ? 'غير محدَّد' : 'Not set';
  String get setup_adhanLead => _ar
      ? 'التنبيه عند دخول وقت كل صلاة من الصلوات الخمس.'
      : 'An alert when the time of each of the five prayers begins.';
  String get setup_adhanGroup =>
      _ar ? 'التنبيه عند دخول وقت الصلاة' : 'Alert when the prayer time begins';
  String get setup_adhanNote =>
      _ar ? 'يصمت عندما يكون الهاتف صامتًا' : 'Silent when the phone is silent';
  String get setup_tone => _ar ? 'نغمة' : 'Notification tone';
  String get setup_toneNote =>
      _ar ? 'نغمة الإشعارات في الهاتف' : 'The usual tone of the phone';
  String get setup_noneNote =>
      _ar ? 'المواقيت داخل التطبيق فقط' : 'Times inside the app only';
  String get setup_prompt => _ar
      ? 'سيطلب الهاتف بعد ذلك السماح بالإشعارات. تنبيه كل صلاة والتذكير قبلها في الإعدادات.'
      : 'The phone will then ask to allow notifications. The alert of each prayer and the reminder before it are in Settings.';
  String get setup_needsPlace => _ar
      ? 'يبدأ التنبيه بعد تحديد الموقع أو اختيار مدينة.'
      : 'The alerts begin once a location is found or a city is chosen.';
  String get setup_turnOnAdhan => _ar ? 'تفعيل الأذان' : 'Turn on adhan';
  String get setup_turnOnTone => _ar ? 'تفعيل النغمة' : 'Turn on tone';
  String get setup_blocked =>
      _ar ? 'الإشعارات غير مسموحة' : 'Notifications are not allowed';
  String get setup_blockedBody => _ar
      ? 'لا يصدر الأذان قبل السماح بها. الاختيار محفوظ.'
      : 'The adhan cannot sound until they are allowed. The choice is saved.';
  String get setup_blockedBodyTone => _ar
      ? 'لا تصدر النغمة قبل السماح بها. الاختيار محفوظ.'
      : 'The tone cannot sound until they are allowed. The choice is saved.';
  String get setup_finish => _ar ? 'إنهاء الإعداد' : 'Finish setup';
  String get setup_openPhoneSettings =>
      _ar ? 'فتح إعدادات الهاتف' : 'Open device settings';
  String get setup_exactLead => _ar
      ? 'ينطلق الأذان في وقته تمامًا بعد السماح بالمنبهات الدقيقة. من دونها قد يتأخر.'
      : 'The adhan starts exactly on time once exact alarms are allowed. Without them it may be late.';
  String get setup_exactLeadTone => _ar
      ? 'تنطلق النغمة في وقتها تمامًا بعد السماح بالمنبهات الدقيقة. من دونها قد تتأخر.'
      : 'The tone starts exactly on time once exact alarms are allowed. Without them it may be late.';
  String get setup_exact => _ar ? 'المنبهات الدقيقة' : 'Exact alarms';
  String get setup_notAllowed => _ar ? 'غير مسموحة' : 'Not allowed';
  String get setup_exactNote => _ar
      ? 'بعد الرجوع من إعدادات الهاتف تظهر النتيجة هنا.'
      : 'The result shows here on return from device settings.';
  String get setup_exactSkip =>
      _ar ? 'المتابعة بلا هذا الإذن' : 'Continue without this permission';
  String setup_step(String step) =>
      _ar ? 'الخطوة $step من ٣' : 'Step $step of 3';
  String get boot_title =>
      _ar ? 'تعذّر فتح بيانات التطبيق' : 'The app data could not be opened';
  String get boot_body => _ar
      ? 'لم يُحذف شيء من المحفوظات أو مواضع القراءة أو الإعدادات.'
      : 'Nothing was deleted from the saved items, reading places or settings.';
  String get boot_full => _ar
      ? 'مساحة الهاتف ممتلئة. يلزم إخلاء بعض المساحة.'
      : 'The phone storage is full. Some space needs to be freed.';
  String get boot_repeat => _ar ? 'إذا تكرّر ذلك' : 'If this repeats';
  String get boot_repeatBody => _ar
      ? 'إعادة تشغيل الهاتف، ثم التأكد من وجود مساحة خالية.'
      : 'Restart the phone, then check that there is free space.';
  String get boot_delete => _ar
      ? 'حذف التطبيق يمحو المحفوظات'
      : 'Deleting the app erases the saved items';
  String get boot_deleteBody => _ar
      ? 'لا حاجة إليه لحل المشكلة.'
      : 'It is not needed to solve the problem.';
  String get player_open => _ar ? 'فتح المشغّل' : 'Open the player';
  String get player_minimize => _ar ? 'تصغير المشغّل' : 'Minimise the player';
  String player_place(String surah, String ayah, String count) =>
      _ar ? '$surah، الآية $ayah من $count' : '$surah, ayah $ayah of $count';
  String player_openPage(String page) =>
      _ar ? 'فتح صفحة $page عند الآية' : 'Open page $page at the ayah';
  String player_fromAyahToEnd(String ayah) => _ar
      ? 'من الآية $ayah إلى نهاية السورة'
      : 'From ayah $ayah to the end of the surah';
  String player_fromAyahTo(String from, String to) =>
      _ar ? 'من الآية $from إلى الآية $to' : 'From ayah $from to ayah $to';
  String player_fromPlaceTo(String from, String to) =>
      _ar ? 'من $from إلى $to' : 'From $from to $to';
  String get player_toSurahEnd =>
      _ar ? 'حتى نهاية السورة' : 'To the end of the surah';
  String get player_toPageEnd =>
      _ar ? 'حتى نهاية الصفحة' : 'To the end of the page';
  String player_toAyah(String ayah) =>
      _ar ? 'حتى الآية $ayah' : 'To ayah $ayah';
  String player_toPlace(String place) => _ar ? 'حتى $place' : 'To $place';
  String get player_start => _ar ? 'بدء الاستماع' : 'Start listening';
  String player_fetching(String ayah) =>
      _ar ? 'جارٍ تحميل الآية $ayah' : 'Fetching ayah $ayah';
  String get player_slow => _ar
      ? 'الاتصال بطيء، والتحميل مستمر'
      : 'The connection is slow, and fetching goes on';
  String player_failed(String ayah) =>
      _ar ? 'تعذّر تشغيل الآية $ayah' : 'Ayah $ayah could not be played';
  String get player_offline =>
      _ar ? 'لا يوجد اتصال بالإنترنت.' : 'There is no internet connection.';
  String get player_offlineHint => _ar
      ? 'الآيات المنزّلة تعمل دون اتصال.'
      : 'Downloaded ayat work without a connection.';
  String player_nextFailed(String ayah) => _ar
      ? 'تعذّر تحميل الآية $ayah حتى الآن'
      : 'Ayah $ayah could not be fetched so far';
  String player_stoppedAdhan(String prayer) => _ar
      ? 'توقّفت التلاوة لأذان $prayer، والمتابعة من الموضع نفسه'
      : 'Recitation stopped for the $prayer adhan and continues from the same point';
  String get player_stoppedCall => _ar
      ? 'توقّفت التلاوة لورود مكالمة، والمتابعة من الموضع نفسه'
      : 'Recitation stopped for a call and continues from the same point';
  String get player_stoppedSound => _ar
      ? 'توقّفت التلاوة لبدء صوت آخر'
      : 'Recitation stopped because another sound started';
  String get player_stoppedHeadphones => _ar
      ? 'توقّفت التلاوة لفصل السمّاعة'
      : 'Recitation stopped because the headphones were removed';
  String get player_stoppedTimer => _ar
      ? 'توقّفت التلاوة لانتهاء المؤقّت'
      : 'Recitation stopped because the timer ended';
  String get player_continue =>
      _ar ? 'متابعة التلاوة' : 'Continue the recitation';
  String player_ayahTime(String count, String total) =>
      _ar ? 'المرة $count من $total' : 'Time $count of $total';
  String player_ayahTimeEndless(String count) =>
      _ar ? 'المرة $count، بلا توقف' : 'Time $count, endless';
  String player_passageTime(String count, String total) =>
      _ar ? 'المقطع: المرة $count من $total' : 'Passage: time $count of $total';
  String player_passageTimeEndless(String count) =>
      _ar ? 'المقطع: المرة $count، بلا توقف' : 'Passage: time $count, endless';
  String get player_repeatWait => _ar ? 'مهلة للترديد' : 'Pause to repeat';
  String player_sleepAt(String time) => _ar
      ? 'تتوقف التلاوة عند $time، بعد اكتمال الآية'
      : 'Recitation stops at $time, after the ayah is complete';
  String get player_sleepAtSurahEnd => _ar
      ? 'تتوقف التلاوة عند نهاية السورة'
      : 'Recitation stops at the end of the surah';
  String player_basmala(String ayah) =>
      _ar ? 'البسملة، ثم الآية $ayah' : 'Basmala, then ayah $ayah';
  String get player_sleepTimer => _ar ? 'مؤقّت النوم' : 'Sleep timer';
  String get player_noTimer => _ar ? 'بلا مؤقّت' : 'No timer';
  String get player_oneHour => _ar ? 'ساعة واحدة' : 'One hour';
  String get player_surahEnd => _ar ? 'نهاية السورة' : 'End of the surah';
  String get player_reciter => _ar ? 'القارئ' : 'Reciter';
  String get player_speed => _ar ? 'السرعة' : 'Speed';
  String player_speedValue(String speed) =>
      _ar ? 'السرعة $speed' : 'Speed $speed';
  String get player_speedNote => _ar
      ? 'تبقى السرعة المختارة للتلاوات التالية.'
      : 'The chosen speed stays for later recitations.';
  String get player_once => _ar ? 'مرة واحدة' : 'Once';
  String get player_endless => _ar ? 'بلا توقف' : 'Endless';
  String player_repeatAyah(String times) =>
      _ar ? 'الآية $times' : 'Ayah $times';
  String player_repeatPassage(String times) =>
      _ar ? 'المقطع $times' : 'Passage $times';
  String player_repeatBoth(String ayah, String passage) =>
      _ar ? 'الآية $ayah، المقطع $passage' : 'Ayah $ayah, passage $passage';
  String get player_backToOptions =>
      _ar ? 'رجوع إلى خيارات المشغّل' : 'Back to the player options';
  String get player_chooseOnPage =>
      _ar ? 'التحديد على الصفحة' : 'Choose on the page';
  String get player_from => _ar ? 'من الآية' : 'From ayah';
  String get player_to => _ar ? 'إلى الآية' : 'To ayah';
  String get player_wholeSurah => _ar ? 'السورة كلها' : 'Whole surah';
  String get player_wholePage => _ar ? 'الصفحة كلها' : 'Whole page';
  String get player_passageStart =>
      _ar ? 'بداية المقطع' : 'Start of the passage';
  String get player_passageEnd => _ar ? 'نهاية المقطع' : 'End of the passage';
  String player_less(String what) => _ar ? '$what، إنقاص' : '$what, decrease';
  String player_more(String what) => _ar ? '$what، زيادة' : '$what, increase';
  String player_type(String what, String value) =>
      _ar ? '$what، $value، إدخال رقم' : '$what, $value, type a number';
  String get player_endlessNone => _ar ? 'لا' : 'No';
  String get player_endlessAyah => _ar ? 'الآية' : 'Ayah';
  String get player_endlessPassage => _ar ? 'المقطع' : 'Passage';
  String get player_gapTitle =>
      _ar ? 'مهلة للترديد بعد كل مرة' : 'Pause to repeat after each time';
  String get player_gapNone => _ar ? 'بلا مهلة' : 'No pause';
  String get player_gapAyah => _ar ? 'بقدر الآية' : 'As long as the ayah';
  String player_total(String ayat, String recitations) =>
      _ar ? '$ayat، $recitations في المجموع' : '$ayat, $recitations in total';
  String player_totalEndlessPassage(String ayat) => _ar
      ? '$ayat، والمقطع يتكرر حتى إنهاء التلاوة'
      : '$ayat, and the passage repeats until the recitation is ended';
  String player_totalEndlessAyah(String ayat) => _ar
      ? '$ayat، والآية تتكرر حتى إنهاء التلاوة'
      : '$ayat, and the ayah repeats until the recitation is ended';
  String get player_crossing => _ar
      ? 'مقطع من سورتين: طرفاه ثابتان، ويمكن تغيير عدد المرات.'
      : 'A passage across surahs: its ends are fixed, and the counts can change.';
  String player_passageAt(String from, String to, String ayah) => _ar
      ? 'المقطع من $from إلى $to، والتلاوة عند الآية $ayah'
      : 'Passage from $from to $to, reciting ayah $ayah';
  String player_ayahText(String ayah, String surah) => _ar
      ? 'نص الآية $ayah من سورة $surah'
      : 'Text of ayah $ayah of Surah $surah';
  String get player_downloaded =>
      _ar ? 'منزّلة للاستماع دون اتصال' : 'Downloaded for listening offline';
  String get player_downloadFailed =>
      _ar ? 'تعذّر تنزيل السورة' : 'The surah could not be downloaded';
  String player_deleteTitle(String surah) =>
      _ar ? 'حذف تنزيل سورة $surah؟' : 'Delete the download of $surah?';
  String player_deleteBody(String reciter) => _ar
      ? 'تُحذف تلاوة $reciter من الهاتف. الاستماع إليها بعد ذلك يحتاج إلى الإنترنت.'
      : 'The recitation by $reciter is deleted from the phone. Listening to it afterwards needs the internet.';
  String player_downloadFailedNamed(String surah) =>
      _ar ? 'تعذّر تنزيل سورة $surah' : 'Surah $surah could not be downloaded';
  String get recitations_note => _ar
      ? 'يستمر التنزيل ما دام التطبيق مفتوحًا، وما اكتمل منه يبقى.'
      : 'Downloads continue while the app is open, and what is complete stays.';
  String get recitations_download => _ar ? 'تنزيل' : 'Download';
  String get recitations_delete => _ar ? 'حذف' : 'Delete';
  String recitations_progress(String percent) =>
      _ar ? 'جارٍ التنزيل، $percent٪' : 'Downloading, $percent%';
  String get recitations_downloaded => _ar
      ? 'منزّلة، تُسمع دون اتصال'
      : 'Downloaded, plays without a connection';
  String get recitations_failedOffline =>
      _ar ? 'تعذّر لعدم الاتصال بالإنترنت' : 'Failed: no internet connection';
  String recitations_failed(String cause) =>
      _ar ? 'تعذّر التنزيل. $cause' : 'Download failed. $cause';
  String recitations_downloadSurah(String surah) =>
      _ar ? 'تنزيل سورة $surah' : 'Download surah $surah';
  String recitations_cancelSurah(String surah) =>
      _ar ? 'إلغاء تنزيل سورة $surah' : 'Cancel the download of surah $surah';
  String recitations_deleteSurah(String surah) =>
      _ar ? 'حذف تنزيل سورة $surah' : 'Delete the download of surah $surah';
  String recitations_retrySurah(String surah) => _ar
      ? 'إعادة المحاولة، تنزيل سورة $surah'
      : 'Try again, download surah $surah';
  String get recitations_none =>
      _ar ? 'لا سور منزّلة بصوته' : 'No surahs downloaded in this voice';
  String get recitations_two =>
      _ar ? 'سورتان منزّلتان بصوته' : '2 surahs downloaded in this voice';
  String recitations_count(String surahs) =>
      _ar ? '$surahs منزّلة بصوته' : '$surahs downloaded in this voice';
  String get recitations_noMatch =>
      _ar ? 'لا توجد سورة بهذا الاسم' : 'No surah has this name';
  String reciters_subtitle(String people, String voices) => _ar
      ? '$people قارئًا، $voices تلاوة'
      : '$people reciters, $voices recitations';
  String get reciters_current => _ar ? 'القارئ الحالي' : 'Current reciter';
  String get reciters_several => _ar ? 'أكثر من أسلوب' : 'More than one style';
  String get reciters_single => _ar ? 'أسلوب واحد' : 'One style';
  String reciters_restart(String ayah) => _ar
      ? 'عند اختيار قارئ آخر تُعاد الآية $ayah من أولها بصوته.'
      : 'Choosing another reciter starts ayah $ayah again from its beginning.';
  String reciters_downloaded(String surah) =>
      _ar ? 'سورة $surah منزّلة' : 'Surah $surah is downloaded';
  String reciters_notDownloaded(String surah) => _ar
      ? 'سورة $surah غير منزّلة بصوته'
      : 'Surah $surah is not downloaded in this voice';
  String get reciters_offline =>
      _ar ? 'تعمل دون اتصال' : 'Work without a connection';
  String get set_title => _ar ? 'الإعدادات' : 'Settings';
  String get set_groupView => _ar ? 'العرض' : 'View';
  String get set_groupPrayer => _ar ? 'الصلاة' : 'Prayer';
  String get set_groupReading =>
      _ar ? 'القراءة والاستماع' : 'Reading and listening';
  String get set_groupApp => _ar ? 'التطبيق' : 'App';
  String get set_appearance => _ar ? 'المظهر' : 'Appearance';
  String get set_timeFormat => _ar ? 'صيغة الوقت' : 'Time format';
  String get set_hours12 => _ar ? '١٢ ساعة' : '12 hours';
  String get set_hours24 => _ar ? '٢٤ ساعة' : '24 hours';
  String get set_arabic => _ar ? 'العربية' : 'العربية';
  String get set_english => _ar ? 'English' : 'English';
  String get set_alerts => _ar ? 'الأذان والتذكيرات' : 'Adhan and reminders';
  String set_alertsWorking(String prayers) =>
      _ar ? '$prayers، التنبيهات تعمل' : '$prayers, alerts working';
  String get set_method => _ar ? 'حساب المواقيت' : 'Prayer time calculation';
  String set_methodAuto(String method) =>
      _ar ? '$method، تلقائي' : '$method, automatic';
  String get set_methodWaits =>
      _ar ? 'تلقائي، بعد تحديد الموقع' : 'Automatic, once the location is set';
  String get set_reciter => _ar ? 'القارئ' : 'Reciter';
  String get set_mushafDisplay => _ar ? 'عرض المصحف' : 'Mushaf display';
  String set_paperValue(String paper) => _ar ? 'ورق $paper' : '$paper paper';
  String get set_haptics => _ar ? 'الاهتزاز' : 'Haptics';
  String get set_storage =>
      _ar ? 'التنزيلات والمساحة' : 'Downloads and storage';
  String get set_about => _ar ? 'عن التطبيق' : 'About';
  String set_version(String version) =>
      _ar ? 'الإصدار $version' : 'Version $version';
  String get look_autoSub => _ar ? 'يتبع الهاتف' : 'Follows the phone';
  String get look_lightSub => _ar ? 'حبر على ورق أبيض' : 'Ink on white paper';
  String get look_darkSub => _ar ? 'للقراءة ليلًا' : 'For reading at night';
  String get look_paper => _ar ? 'ورقي' : 'Paper';
  String get look_paperSub => _ar ? 'ورق دافئ' : 'Warm paper';
  String get look_mushafPaper => _ar ? 'ورق المصحف' : 'Mushaf paper';
  String get look_mushafPaperSub => _ar
      ? 'يتبع المظهر، ويمكن اختيار لون آخر'
      : 'Follows the theme; another colour can be chosen';
  String get alerts_statusUnknown => _ar
      ? 'تعذّرت قراءة حالة التنبيهات'
      : 'The state of the alerts could not be read';
  String get alerts_statusNoTimes => _ar
      ? 'لا مواقيت محفوظة، فلا تنبيهات مجدولة'
      : 'No saved times, so no alerts are scheduled';
  String get alerts_syncFailed =>
      _ar ? 'تعذّر تحديث التنبيهات' : 'The alerts could not be updated';
  String get alerts_withJumuah => _ar ? 'والجمعة' : 'And Jumu’ah';
  String alerts_reminderBefore(String minutes) =>
      _ar ? 'تذكير قبل الصلاة $minutes' : 'Reminder $minutes before';
  String get alerts_followsSilent =>
      _ar ? 'يتبع الصوت وضع الهاتف الصامت.' : 'Sound follows silent mode.';
  String alerts_followsSilentOne(String prayers) => _ar
      ? 'يتبع الصوت وضع الهاتف الصامت، إلا $prayers: يرن حتى في الوضع الصامت.'
      : 'Sound follows silent mode, except $prayers, which rings even in silent mode.';
  String alerts_followsSilentMany(String prayers) => _ar
      ? 'يتبع الصوت وضع الهاتف الصامت، إلا $prayers: ترن حتى في الوضع الصامت.'
      : 'Sound follows silent mode, except $prayers, which ring even in silent mode.';
  String get alerts_ringsAll => _ar
      ? 'ترن الصلوات كلها حتى في الوضع الصامت.'
      : 'Every prayer rings even in silent mode.';
  String get alerts_strip => _ar ? 'شريط المواقيت' : 'Prayer strip';
  String get state_ok => _ar ? 'التنبيهات تعمل' : 'Alerts are working';
  String get state_mayBeLate =>
      _ar ? 'قد يتأخر الأذان' : 'The adhan may be late';
  String get state_wontArrive =>
      _ar ? 'لن يصل الأذان' : 'The adhan will not arrive';
  String get state_stopped => _ar ? 'توقّفت التنبيهات' : 'Alerts have stopped';
  String get state_needsFix =>
      _ar ? 'إعداد يحتاج إلى إجراء' : 'A setting needs action';
  String get state_okBody => _ar
      ? 'مجدولة ولو لم يُفتح التطبيق، وكل فتح يمدّدها.'
      : 'Scheduled even if the app is not opened, and each opening extends them.';
  String state_okBodyIos(String days) => _ar
      ? 'على iPhone لا تتجدّد إلا بفتح التطبيق، وكل فتح يجدّدها $days.'
      : 'On iPhone they renew only when the app is opened, and each opening renews them for $days.';
  String get state_fixOne => _ar
      ? 'إعداد في الهاتف يحتاج إلى تغيير. التنبيهات ما زالت مجدولة، ولم يُفقد شيء.'
      : 'One setting on the phone needs a change. The alerts are still scheduled and nothing is lost.';
  String get state_fixTwo => _ar
      ? 'إعدادان في الهاتف يحتاجان إلى تغيير. التنبيهات ما زالت مجدولة، ولم يُفقد شيء.'
      : 'Two settings on the phone need a change. The alerts are still scheduled and nothing is lost.';
  String get state_fixMany => _ar
      ? 'إعدادات في الهاتف تحتاج إلى تغيير. التنبيهات ما زالت مجدولة، ولم يُفقد شيء.'
      : 'Settings on the phone need a change. The alerts are still scheduled and nothing is lost.';
  String get state_offBody => _ar
      ? 'اختيارات التنبيه محفوظة، وتعمل بعد السماح بالإشعارات.'
      : 'The alert choices are saved, and work once notifications are allowed.';
  String state_step(String step, String count) =>
      _ar ? 'الخطوة $step من $count' : 'Step $step of $count';
  String get state_exactWhy => _ar
      ? 'غير مسموحة، فقد يصل الأذان بعد دخول الوقت بدقائق.'
      : 'Not allowed, so the adhan may come minutes after the prayer time.';
  String get state_exactHow => _ar
      ? 'في شاشة الهاتف: تفعيل السماح أمام «الفرقان»، ثم الرجوع.'
      : 'On the phone’s screen: turn on the permission beside “Al-Furqan”, then come back.';
  String get state_batteryWhy => _ar
      ? 'مقيّد، فقد يوقف الهاتف التنبيه بعد إغلاق التطبيق.'
      : 'Restricted, so the phone may stop the alert after the app is closed.';
  String get state_batteryHow =>
      _ar ? 'يلزم اختيار «بدون قيود».' : '“Unrestricted” has to be chosen.';
  String get state_notificationsWhy => _ar
      ? 'الإشعارات غير مسموحة، فلن يصل الأذان.'
      : 'Notifications are not allowed, so the adhan will not arrive.';
  String state_blockedTitle(String name) =>
      _ar ? 'تنبيه «$name» محجوب' : 'The “$name” alert is blocked';
  String state_blockedWhy(String name) => _ar
      ? 'تنبيه «$name» محجوب في إعدادات الهاتف.'
      : 'The “$name” alert is blocked in the phone’s settings.';
  String state_blockedHow(String name) => _ar
      ? 'في شاشة الهاتف: تفعيل «$name» من فئات الإشعارات، ثم الرجوع.'
      : 'On the phone’s screen: turn on “$name” in the notification categories, then come back.';
  String get state_categoryAdhan => _ar ? 'الأذان' : 'Adhan';
  String get state_categoryTone => _ar ? 'نغمة الصلاة' : 'Prayer tone';
  String get state_categoryVibrate =>
      _ar ? 'اهتزاز وقت الصلاة' : 'Prayer vibration';
  String get state_categorySilent => _ar ? 'تنبيه بلا صوت' : 'Silent alert';
  String get state_noTimesTitle => _ar ? 'لا مواقيت محفوظة' : 'No saved times';
  String get state_noTimesWhy => _ar
      ? 'لا مواقيت محفوظة. يلزم تحديد الموقع.'
      : 'No saved times. The location has to be set.';
  String get state_ended =>
      _ar ? 'انتهت التنبيهات المجدولة' : 'The scheduled alerts have ended';
  String get state_endedWhy => _ar
      ? 'فتح التطبيق يجدّدها. إذا بقيت هذه الرسالة، يلزم تحديث المواقيت.'
      : 'Opening the app renews them. If this message stays, the times have to be updated.';
  String get state_updateTimes => _ar ? 'تحديث المواقيت' : 'Update the times';
  String get state_next => _ar ? 'التنبيه التالي' : 'Next alert';
  String state_nextTomorrow(String prayer, String time) =>
      _ar ? '$prayer غدًا $time' : '$prayer tomorrow $time';
  String get state_works => _ar ? 'يعمل' : 'Works';
  String get state_battery => _ar ? 'البطارية' : 'Battery';
  String get state_silentRow =>
      _ar ? 'الوضع الصامت وعدم الإزعاج' : 'Silent mode and Do Not Disturb';
  String get state_silentRowSub => _ar
      ? 'لا يفحصهما التطبيق، ويتبعهما الصوت'
      : 'The app does not check these; the sound follows them';
  String state_silentRowExcept(String prayers) => _ar
      ? 'لا يفحصهما التطبيق، ويتبعهما الصوت إلا في $prayers'
      : 'The app does not check these; the sound follows them except for $prayers';
  String get state_iosClip => _ar
      ? 'مقطع قصير، ٢٦ ثانية، حسب حدود iPhone'
      : 'A short clip of 26 seconds, within iPhone’s limit';
  String get state_iosSilent =>
      _ar ? 'زر الصامت والتركيز' : 'Mute switch and Focus';
  String get state_iosSilentSub => _ar
      ? 'لا يفحصهما التطبيق، وقد يمنعان الصوت أو الإشعار'
      : 'The app does not check these; they may stop the sound or the alert';
  String get state_byHand => _ar
      ? 'لا يستطيع التطبيق قراءة هذه الإعدادات، فيكفي تأكيدها باليد مرة واحدة.'
      : 'The app cannot read these settings; confirming them by hand once is enough.';
  String get state_autostart => _ar ? 'التشغيل التلقائي' : 'Autostart';
  String get state_powerSaving => _ar ? 'توفير البطارية' : 'Battery saver';
  String get state_powerSavingSub => _ar
      ? 'اختيار «بدون قيود» لمنع تأخير الأذان.'
      : 'Choose “No restrictions” so the adhan is not delayed.';
  String get state_lockSub => _ar
      ? 'بسحب بطاقته إلى الأسفل حتى يظهر القفل.'
      : 'Pull its card down until the lock appears.';
  String get state_confirmed => _ar ? 'مؤكَّد باليد' : 'Confirmed by hand';
  String get state_notConfirmed => _ar ? 'لم يُؤكَّد بعد' : 'Not confirmed yet';
  String get state_open => _ar ? 'فتح' : 'Open';
  String state_openNamed(String name) =>
      _ar ? 'فتح إعداد $name' : 'Open the $name setting';
  String get state_openFailed => _ar
      ? 'تعذّر فتح الإعداد. مكانه: إعدادات الهاتف، التطبيقات، الفرقان.'
      : 'The setting could not be opened. It is in the phone’s settings, Apps, Al-Furqan.';
  String get state_test => _ar ? 'تجربة الأذان' : 'Test the adhan';
  String get test_soundOf => _ar ? 'صوت صلاة' : 'Sound of';
  String get test_group =>
      _ar ? 'الصلاة التي يُجرَّب صوتها' : 'The prayer whose sound is tested';
  String test_arrives(String sound, String time) =>
      _ar ? '$sound، يصل $time' : '$sound, arrives $time';
  String get test_playing =>
      _ar ? 'الأذان يعمل الآن' : 'The adhan is playing now';
  String get test_arrived => _ar ? 'وصل التنبيه' : 'The alert arrived';
  String get test_again => _ar ? 'إعادة التجربة' : 'Test again';
  String get test_cancel => _ar ? 'إلغاء التجربة' : 'Cancel the test';
  String get test_cancelled =>
      _ar ? 'أُلغيت التجربة' : 'The test was cancelled';
  String get test_stop => _ar ? 'إيقاف' : 'Stop';
  String get test_blocked => _ar
      ? 'لن يعمل الأذان: الإشعارات غير مسموحة.'
      : 'The adhan will not sound: notifications are not allowed.';
  String get test_exact => _ar
      ? 'المنبهات الدقيقة غير مسموحة، فقد يتأخر الأذان.'
      : 'Exact alarms are not allowed, so the adhan may be late.';
  String get test_failed => _ar
      ? 'تعذّر جدولة الأذان التجريبي'
      : 'The test adhan could not be scheduled';
  String get test_clip => _ar ? 'مقطع من الأذان' : 'A clip of the adhan';
  String get test_noSound =>
      _ar ? 'إذا لم يُسمع الصوت' : 'If no sound is heard';
  String get test_tipSilent => _ar
      ? 'الهاتف على الوضع الصامت، والصوت يتبعه ما لم يُفعَّل «يرن حتى في الوضع الصامت».'
      : 'The phone is on silent, and the sound follows it unless “Rings in silent mode” is on.';
  String get test_tipVolume =>
      _ar ? 'مستوى صوت الإشعارات منخفض.' : 'The notification volume is low.';
  String get test_tipDnd =>
      _ar ? '«عدم الإزعاج» مفعّل في الهاتف.' : '“Do Not Disturb” is on.';
  String get method_asr => _ar ? 'مذهب العصر' : 'Asr school';
  String get method_asrShafi =>
      _ar ? 'الشافعي والمالكي والحنبلي' : 'Shafi’i, Maliki and Hanbali';
  String get method_asrDefault => _ar ? 'الافتراضي' : 'Default';
  String get method_asrHanafi => _ar ? 'الحنفي' : 'Hanafi';
  String get method_asrHanafiSub => _ar
      ? 'يدخل العصر في وقت متأخر عن الافتراضي'
      : 'Asr begins later than the default';
  String get method_group => _ar ? 'طريقة الحساب' : 'Calculation method';
  String get method_auto => _ar ? 'تلقائي' : 'Automatic';
  String method_autoWhy(String country) => _ar
      ? 'اختيرت لأن الموقع في $country، وتتغيّر بتغيّر البلد.'
      : 'Chosen because the location is in $country; it changes with the country.';
  String get method_autoFallback => _ar
      ? 'لعدم وجود طريقة خاصة بالبلد'
      : 'Because the country has no method of its own';
  String get method_autoWaits =>
      _ar ? 'تُختار بعد تحديد الموقع' : 'Chosen once the location is set';
  String get method_other => _ar ? 'طريقة أخرى' : 'Another method';
  String get method_note => _ar
      ? 'يحتاج التغيير إلى الاتصال بالإنترنت لتحميل المواقيت الجديدة، وتبقى المواقيت الحالية حتى يكتمل.'
      : 'A change needs a connection to load the new times; the current ones stay until it finishes.';
  String get method_pending => _ar ? 'لم تُحدَّث بعد' : 'Not updated yet';
  String get method_offline => _ar
      ? 'تُطبَّق الطريقة عند الاتصال بالإنترنت'
      : 'The method is applied when there is a connection';
  String get method_makkah => _ar ? 'مكة المكرمة' : 'Makkah';
  String get method_karachi => _ar ? 'كراتشي' : 'Karachi';
  String get method_tehran => _ar ? 'طهران' : 'Tehran';
  String get method_diyanet => _ar ? 'ديانت' : 'Diyanet';
  String get method_ummAlQura => _ar ? 'أم القرى' : 'Umm al-Qura';
  String get method_karachiName =>
      _ar ? 'جامعة العلوم الإسلامية' : 'University of Islamic Sciences';
  String get method_tehranName =>
      _ar ? 'معهد الجيوفيزياء' : 'Institute of Geophysics';
  String get method_turkeyName => _ar ? 'تركيا' : 'Turkey';
  String get strip_showSub => _ar
      ? 'إشعار ثابت بصلوات اليوم'
      : 'A fixed notification with today’s prayers';
  String get strip_wide => _ar ? 'عرض موسّع' : 'Expanded view';
  String get strip_wideSub => _ar
      ? 'يضيف التاريخ والصلاة التالية'
      : 'Adds the date and the next prayer';
  String get strip_timer => _ar ? 'العدّاد' : 'Countdown';
  String get strip_timerSub =>
      _ar ? 'أرقامه بلغة الهاتف' : 'Its digits follow the phone language';
  String get strip_look =>
      _ar ? 'لون مساحة الأوقات' : 'Colour of the times area';
  String get strip_lookSystem =>
      _ar ? 'تلقائي مع النظام' : 'Automatic with the system';
  String get strip_lookNote => _ar
      ? 'يبقى رأس الإشعار بلون النظام. إذا أُزيل الشريط بالسحب، يعود عند الصلاة التالية.'
      : 'The notification’s header keeps the system colour. If the strip is swiped away, it returns at the next prayer.';
  String get strip_preview => _ar
      ? 'معاينة الشريط في لوحة الإشعارات'
      : 'Preview of the strip in the notification shade';
  String get strip_off => _ar ? 'الشريط متوقف' : 'The strip is off';
  String get strip_notShown => _ar
      ? 'الشريط مفعّل ولا يظهر لأن الإشعارات غير مسموحة'
      : 'The strip is on but does not show because notifications are not allowed';
  String get strip_sample => _ar
      ? 'مثال، تظهر المواقيت بعد تحديد الموقع'
      : 'An example; the times show once the location is set';
  String strip_nextLine(String prayer, String time) =>
      _ar ? 'التالية: $prayer $time' : 'Next: $prayer $time';
  String get strip_appName => _ar ? 'الفرقان' : 'Al-Furqan';
  String get storage_used => _ar ? 'المساحة المستخدمة' : 'Space used';
  String get storage_note => _ar
      ? 'المصحف والأذكار داخل التطبيق، ولا يحتاجان إلى تنزيل.'
      : 'The mushaf and adhkar are inside the app and need no download.';
  String get storage_recitations => _ar ? 'التلاوات' : 'Recitations';
  String get storage_books => _ar ? 'كتب الحديث' : 'Hadith books';
  String get storage_tafsir => _ar ? 'التفسير الميسر' : 'Tafsir al-Muyassar';
  String get storage_tafsirSub =>
      _ar ? 'ما فُتح أثناء القراءة' : 'What was opened while reading';
  String storage_surah(String name) => _ar ? 'سورة $name' : 'Surah $name';
  String storage_deleteSurah(String name) =>
      _ar ? 'حذف تلاوة سورة $name' : 'Delete the recitation of Surah $name';
  String storage_askSurah(String name) =>
      _ar ? 'حذف تلاوة سورة $name؟' : 'Delete the recitation of Surah $name?';
  String storage_askAgain(String size) => _ar
      ? '$size، ويمكن تنزيلها من جديد.'
      : '$size. It can be downloaded again.';
  String storage_deletedSurah(String name) => _ar
      ? 'حُذفت تلاوة سورة $name'
      : 'The recitation of Surah $name was deleted';
  String get storage_deleteFailed =>
      _ar ? 'تعذّر الحذف' : 'The deletion failed';
  String get storage_cached =>
      _ar ? 'آيات محفوظة أثناء الاستماع' : 'Ayat kept while listening';
  String get storage_empty => _ar ? 'لا تنزيلات بعد' : 'No downloads yet';
  String storage_deleteBook(String name) => _ar ? 'حذف $name' : 'Delete $name';
  String storage_askBook(String name) => _ar ? 'حذف $name؟' : 'Delete $name?';
  String storage_deletedBook(String name) =>
      _ar ? 'حُذف $name' : '$name was deleted';
  String get storage_bookWhole => _ar ? 'كامل' : 'Complete';
  String get storage_bookPart => _ar ? 'جزء منه' : 'Part of it';
  String get storage_askTafsir =>
      _ar ? 'حذف نص التفسير المحفوظ؟' : 'Delete the saved tafsir text?';
  String get storage_deletedTafsir =>
      _ar ? 'حُذف نص التفسير المحفوظ' : 'The saved tafsir text was deleted';
  String get storage_askCached => _ar
      ? 'حذف الآيات المحفوظة أثناء الاستماع؟'
      : 'Delete the ayat kept while listening?';
  String get storage_deletedCached => _ar
      ? 'حُذفت الآيات المحفوظة أثناء الاستماع'
      : 'The ayat kept while listening were deleted';
  String storage_kb(String size) => _ar ? '$size كيلوبايت' : '$size KB';
  String storage_mb(String size) => _ar ? '$size ميغابايت' : '$size MB';
  String get storage_mbOne => _ar ? 'ميغابايت واحد' : '1 MB';
  String get storage_mbTwo => _ar ? 'ميغابايتان' : '2 MB';
  String storage_gb(String size) => _ar ? '$size غيغابايت' : '$size GB';
  String get about_sources => _ar ? 'المصادر' : 'Sources';
  String get about_pages => _ar ? 'صفحات المصحف' : 'Mushaf pages';
  String get about_pagesFrom => _ar
      ? 'مصحف المدينة، مجمع الملك فهد'
      : 'Madinah Mushaf, King Fahd Complex';
  String get about_tafsirFrom => _ar
      ? 'مجمع الملك فهد، عبر alquran.cloud'
      : 'King Fahd Complex, through alquran.cloud';
  String get about_recitationsFrom => _ar
      ? 'everyayah، عبر quranicaudio.com'
      : 'everyayah, through quranicaudio.com';
  String get about_times => _ar ? 'المواقيت' : 'Prayer times';
  String get about_cities => _ar ? 'أسماء المدن' : 'City names';
  String get about_cityList => _ar ? 'قائمة المدن' : 'City list';
  String get about_cityListFrom =>
      _ar ? 'GeoNames، رخصة CC BY 4.0' : 'GeoNames, CC BY 4.0';
  String get about_privacy => _ar ? 'الخصوصية' : 'Privacy';
  String get about_privacyBody => _ar
      ? 'لا حساب ولا إعلانات. لجلب المواقيت واسم المدينة يُرسل موقع مقرّب إلى نحو كيلومتر إلى aladhan.com وOpenStreetMap. ويبقى الموقع الدقيق على الهاتف.'
      : 'No account and no ads. To get prayer times and the city name, a location rounded to about one kilometre is sent to aladhan.com and OpenStreetMap. The exact location stays on the device.';
  String get about_privacyFetch => _ar
      ? 'تُجلب التلاوات وكتب الحديث والتفسير من المصادر المذكورة أعلاه.'
      : 'Recitations, hadith books and tafsir are fetched from the sources listed above.';
  String get about_licences => _ar ? 'التراخيص' : 'Licences';
  String get about_licencesSub =>
      _ar ? 'المكتبات والخطوط المستخدمة' : 'The packages and fonts used';
  String get player_fromShort => _ar ? 'من' : 'From';
  String get player_toShort => _ar ? 'إلى' : 'To';
  String player_recitationsMany(String count) =>
      _ar ? '$count تلاوة' : '$count recitations';
  String player_recitationsFew(String count) =>
      _ar ? '$count تلاوات' : '$count recitations';
  String get player_recitationsOne => _ar ? 'تلاوة واحدة' : '1 recitation';
  String get player_recitationsTwo => _ar ? 'تلاوتان' : '2 recitations';
  String get recitations_downloading => _ar ? 'جارٍ التنزيل' : 'Downloading';
  String recitations_percent(String percent) => _ar ? '$percent٪' : '$percent%';
  String get player_twice => _ar ? 'مرتين' : '2 times';
  String get strip_tomorrow => _ar ? 'غدًا' : 'tomorrow';
  String get strip_current => _ar ? 'الصلاة الحالية' : 'current prayer';
  String get search_hint =>
      _ar ? 'سورة أو آية أو ذكر أو حديث' : 'Surah, ayah, dhikr or hadith';
  String get search_recent => _ar ? 'عمليات البحث الأخيرة' : 'Recent searches';
  String get search_recentCleared =>
      _ar ? 'مُسحت عمليات البحث الأخيرة' : 'Recent searches cleared';
  String search_recentRemove(String query) => _ar
      ? 'حذف «$query» من عمليات البحث الأخيرة'
      : 'Remove «$query» from recent searches';
  String get search_kindSurah => _ar ? 'سورة' : 'Surah';
  String get search_kindAyah => _ar ? 'آية' : 'Ayah';
  String get search_kindPhrase => _ar ? 'عبارة' : 'Phrase';
  String get search_kindHadith => _ar ? 'حديث' : 'Hadith';
  String get search_kindDhikr => _ar ? 'ذكر' : 'Dhikr';
  String get search_examples =>
      _ar ? 'أمثلة لما يصل إليه البحث' : 'What search can find';
  String get search_exampleSurah => _ar ? 'الكهف' : 'Al Kahf';
  String get search_exampleSurahNote => _ar
      ? 'السورة، ثم كل ما ورد فيه الاسم'
      : 'The surah, then everything with its name';
  String get search_exampleAyahNote => _ar
      ? 'آية بعينها: رقم السورة ثم الآية'
      : 'One ayah: surah number, then ayah';
  String get search_examplePage => _ar ? 'صفحة ٢٩٤' : 'Page 294';
  String get search_examplePageNote =>
      _ar ? 'صفحة أو جزء من المصحف' : 'A page or a juz of the mushaf';
  String get search_examplePhraseNote => _ar
      ? 'عبارة، بتشكيل أو من دونه'
      : 'An Arabic phrase, with or without vowels';
  String get search_byNumber =>
      _ar ? 'الوصول إلى موضع بالأرقام' : 'Go to a place by number';
  String get search_pad => _ar ? 'سورة وآية' : 'Surah and ayah';
  String get search_openSurah => _ar ? 'فتح السورة' : 'Open surah';
  String get search_openAyah => _ar ? 'فتح الآية' : 'Open ayah';
  String search_surahNumber(String number) =>
      _ar ? 'سورة $number' : 'Surah $number';
  String search_theSurahNumber(String number) =>
      _ar ? 'السورة $number' : 'Surah $number';
  String search_startsOnPage(String page) =>
      _ar ? 'تبدأ في صفحة $page' : 'starts on page $page';
  String search_pageStart(String ayah) =>
      _ar ? 'تبدأ بالآية $ayah' : 'Starts at ayah $ayah';
  String search_juzStartsWith(String surah) =>
      _ar ? 'يبدأ بسورة $surah' : 'Starts in Surah $surah';
  String search_surahHas(String surah, String ayat) =>
      _ar ? 'سورة $surah $ayat.' : 'Surah $surah has $ayat.';
  String get search_ranges => _ar
      ? 'الصفحات من ١ إلى ٦٠٤، والأجزاء من ١ إلى ٣٠، والسور من ١ إلى ١١٤.'
      : 'Pages run from 1 to 604, juz from 1 to 30 and surahs from 1 to 114.';
  String get search_pageRange =>
      _ar ? 'الصفحات من ١ إلى ٦٠٤.' : 'Pages run from 1 to 604.';
  String get search_ayat => _ar ? 'الآيات' : 'Ayat';
  String get search_showAll => _ar ? 'عرض الكل' : 'Show all';
  String search_showAllOf(String group) =>
      _ar ? 'عرض الكل، $group' : 'Show all, $group';
  String search_inBooks(String books) => _ar ? 'في $books' : 'In $books';
  String search_booksDone(String done, String all) =>
      _ar ? 'اكتمل البحث في $done من $all' : '$done of $all books searched';
  String search_allFew(String number) =>
      _ar ? 'عرض الأحاديث $number' : 'Show all $number hadith';
  String search_allMany(String count) =>
      _ar ? 'عرض كل الأحاديث، $count' : 'Show all $count';
  String get search_hadithOnly => _ar
      ? 'لم ترد هذه العبارة في المصحف ولا في الأذكار.'
      : 'This phrase is not in the Quran or the adhkar.';
  String get search_arabicAyat =>
      _ar ? 'البحث في نص الآيات بالعربية.' : 'The ayat are searched in Arabic.';
  String get search_offline =>
      _ar ? 'لا يوجد اتصال بالإنترنت' : 'No internet connection';
  String get search_offlineNote => _ar
      ? 'نص الحديث يحتاج إلى اتصال. الرقم والكتاب متاحان من دونه.'
      : 'The hadith wording needs a connection. Its number and kitab do not.';
  String get search_offlineNoteGrade => _ar
      ? 'نص الحديث يحتاج إلى اتصال. الرقم والكتاب والدرجة متاحة من دونه.'
      : 'The hadith wording needs a connection. Its number, kitab and grade do not.';
  String get search_offlineEnglish => _ar
      ? 'البحث في ترجمة الأحاديث يحتاج إلى اتصال. الكتب المنزّلة يُبحث فيها من دونه.'
      : 'Searching the hadith translations needs a connection. Downloaded books are searched without one.';
  String get search_offlineBooks => _ar
      ? 'الكتب المنزّلة تُقرأ كاملة دون اتصال.'
      : 'Downloaded books can be read in full offline.';
  String search_bookFailed(String book) =>
      _ar ? 'تعذّر البحث في $book' : '$book could not be searched';
  String get search_otherOrder =>
      _ar ? 'لا نتائج بهذا الترتيب' : 'No results in this order';
  String get search_otherOrderNote => _ar
      ? 'الكلمات نفسها وردت بترتيب آخر.'
      : 'The same words appear in another order.';
  String search_wordAlone(String word) =>
      _ar ? 'كلمة «$word» وحدها' : 'The word «$word» alone';
  String search_noWord(String word) =>
      _ar ? 'لا نتائج لكلمة «$word»' : 'No results for «$word»';
  String get search_noPhrase =>
      _ar ? 'لا نتائج لهذه العبارة' : 'No results for this phrase';
  String get search_searched => _ar
      ? 'شمل البحث المصحف والأذكار وكتب الحديث السبعة.'
      : 'Searched the Quran, the adhkar and the seven hadith books.';
  String get search_closest =>
      _ar ? 'أقرب اسم سورة إليها:' : 'Closest surah name:';
  String search_searchFor(String name) =>
      _ar ? 'البحث عن «$name»' : 'Search for «$name»';
  String get search_new => _ar ? 'بحث جديد' : 'New search';
  String search_inBook(String book) => _ar ? 'في $book' : 'In $book';
  String search_shownOf(String shown, String total) =>
      _ar ? '$shown من $total' : '$shown of $total';
  String get search_noHadith =>
      _ar ? 'لا توجد أحاديث مطابقة' : 'No matching hadith';
  String search_ayatWith(String words) =>
      _ar ? 'آيات فيها «$words»' : 'Ayat with «$words»';
  String search_mushafOrder(String count) =>
      _ar ? '$count بترتيب المصحف' : '$count, in mushaf order';
  String search_moreAyat(String count) => _ar
      ? 'بقيت $count. إضافة كلمة أخرى تحدّد البحث.'
      : '$count more. Another word narrows the search.';
  String get search_hadithTitle =>
      _ar ? 'الأحاديث المطابقة' : 'Matching hadith';
  String get search_filteredEmpty =>
      _ar ? 'لا نتائج مع هذه التصفية' : 'No results with this filter';
  String get search_clearFilter => _ar ? 'إزالة التصفية' : 'Remove the filter';
  String get search_slotSurah => _ar ? 'السورة' : 'Surah';
  String get search_slotAyah => _ar ? 'الآية' : 'Ayah';
  String get search_slotPage => _ar ? 'الصفحة' : 'Page';
  String get search_or => _ar ? 'أو' : 'or';
  String get search_deleteDigit => _ar ? 'حذف رقم' : 'Delete digit';
  String get search_allSurahs => _ar ? 'كل السور' : 'All surahs';
  String get search_kindPage => _ar ? 'صفحة' : 'Page';
  String get search_kindJuz => _ar ? 'جزء' : 'Juz';
  String get search_kindNumber => _ar ? 'رقم' : 'Number';
  String get search_openPage => _ar ? 'فتح الصفحة' : 'Open page';
  String get search_openJuz => _ar ? 'فتح الجزء' : 'Open juz';
  String search_threePlaces(String number) =>
      _ar ? 'ثلاثة مواضع برقم $number' : 'Three places numbered $number';
  String search_twoPlaces(String number) =>
      _ar ? 'موضعان برقم $number' : 'Two places numbered $number';
  String search_onePlace(String number) =>
      _ar ? 'موضع واحد برقم $number' : 'One place numbered $number';
  String search_ayahByNumbers(String example) => _ar
      ? 'آية بعينها: رقم السورة ثم رقم الآية، مثل $example'
      : 'One ayah: surah number, then ayah number, such as $example';
  String get search_twoBooks => _ar ? 'كتابين' : '2 books';
  String get search_fewWords => _ar
      ? 'الأربعة الخمسة الستة السبعة الثمانية التسعة العشرة'
      : 'four five six seven eight nine ten';
  String get search_textsNeedNet => _ar
      ? 'يلزم اتصال بالإنترنت لعرض النصوص'
      : 'The texts need an internet connection';
  String get search_allBooks => _ar ? 'كل الكتب' : 'All books';
  String get search_examplePhrase => _ar ? 'لدنك رحمة' : 'لدنك رحمة';
  String get search_recentRemoved => _ar ? 'حُذف البحث' : 'Search removed';
  String search_juzStart(String ayah) =>
      _ar ? 'يبدأ بالآية $ayah' : 'Starts at ayah $ayah';
  String get search_searchAll =>
      _ar ? 'إزالة، والبحث في كل الكتب' : 'Remove, and search all books';
  String get test_missing =>
      _ar ? 'لم يصل التنبيه بعد' : 'The alert has not arrived yet';
  String storage_freed(String text, String size) =>
      _ar ? '$text، وتوفّرت مساحة $size' : '$text. $size freed';
  String storage_bookWholeName(String name) =>
      _ar ? '$name كاملًا' : '$name complete';
  String storage_booksWhole(String count) =>
      _ar ? '$count كاملة' : '$count complete';
  String get storage_booksWholeTwo =>
      _ar ? 'كتابان كاملان' : '2 books complete';
  String storage_bookPartName(String name) =>
      _ar ? 'جزء من $name' : 'Part of $name';
  String storage_booksPart(String count) =>
      _ar ? 'أجزاء من $count' : 'Parts of $count';
  String get storage_booksPartTwo =>
      _ar ? 'أجزاء من كتابين' : 'Parts of 2 books';
  String storage_both(String whole, String part) =>
      _ar ? '$whole، و$part' : '$whole. $part';
  String get storage_confirm => _ar ? 'تأكيد الحذف' : 'Confirm deleting';
  String get storage_deleteCached => _ar
      ? 'حذف الآيات المحفوظة أثناء الاستماع'
      : 'Delete the ayat kept while listening';
  String get storage_deleteTafsir =>
      _ar ? 'حذف نص التفسير المحفوظ' : 'Delete the saved tafsir text';
  String get storage_failed =>
      _ar ? 'تعذّر حساب المساحة' : 'The space could not be measured';
  String get about_copyText =>
      _ar ? 'نص الآية عند النسخ' : 'Text of a copied ayah';
  String get about_copyTextFrom =>
      _ar ? 'مشروع تنزيل، tanzil.net' : 'Tanzil Project, tanzil.net';
  String get share_title => _ar ? 'مشاركة الآية' : 'Share the ayah';
  String get share_format => _ar ? 'نوع المشاركة' : 'Share as';
  String get share_image => _ar ? 'صورة' : 'Image';
  String get share_video => _ar ? 'فيديو' : 'Video';
  String get share_text => _ar ? 'نص' : 'Text';
  String get share_sendImage => _ar ? 'مشاركة الصورة' : 'Share the image';
  String get share_sendVideo => _ar ? 'مشاركة الفيديو' : 'Share the video';
  String get share_sendText => _ar ? 'مشاركة النص' : 'Share the text';
  String share_imagePreview(String ayah) =>
      _ar ? 'معاينة الصورة: $ayah' : 'Image preview: $ayah';
  String share_videoPreview(String ayah) =>
      _ar ? 'معاينة الفيديو: $ayah' : 'Video preview: $ayah';
  String get share_tafsirImage => _ar
      ? 'يُضاف نصه كاملًا تحت الآية'
      : 'Its full text is added under the ayah';
  String get share_tafsirVideo =>
      _ar ? 'يُضاف ما يتسع له الإطار' : 'As much as the frame holds is added';
  String get share_tafsirLoading =>
      _ar ? 'جارٍ تحميل التفسير' : 'Loading the tafsir';
  String get share_tafsirOffline => _ar
      ? 'تعذّر تحميل التفسير لعدم الاتصال بالإنترنت'
      : 'The tafsir could not load: no internet connection';
  String get share_tafsirNoRoom => _ar
      ? 'لا يتسع الإطار للتفسير مع هذه الآية'
      : 'The frame has no room for the tafsir with this ayah';
  String share_tafsirMissing(String ayah) => _ar
      ? 'تعذّر تحميل تفسير الآية $ayah'
      : 'The tafsir of ayah $ayah could not load';
  String share_tafsirNoRoomFor(String ayah) => _ar
      ? 'لا يتسع الإطار للتفسير مع الآية $ayah'
      : 'The frame has no room for the tafsir with ayah $ayah';
  String get share_paper => _ar ? 'الورق' : 'Paper';
  String share_from(String ayah) => _ar ? 'من الآية $ayah' : 'From ayah $ayah';
  String share_to(String ayah) => _ar ? 'إلى الآية $ayah' : 'to ayah $ayah';
  String get share_limit => _ar ? 'الحد ٦٠ ثانية' : 'Limit 60';
  String share_measuring(String ayah) =>
      _ar ? 'جارٍ حساب مدة الآية $ayah' : 'Measuring ayah $ayah';
  String share_tooLong(String ayah, String duration) => _ar
      ? 'الآية $ayah مدتها $duration، وبها تتجاوز المدة ٦٠ ثانية.'
      : 'Ayah $ayah takes $duration, which takes the video past 60 seconds.';
  String get share_tenAyat => _ar ? 'الحد ١٠ آيات' : 'The limit is 10 ayat';
  String share_surahEnd(String ayah) =>
      _ar ? 'الآية $ayah آخر السورة' : 'Ayah $ayah is the last of the surah';
  String get share_longVideo => _ar
      ? 'قد تقصّ بعض التطبيقات الفيديو الأطول من ٦٠ ثانية.'
      : 'Some apps may trim a video longer than 60 seconds.';
  String share_addAyah(String ayah) =>
      _ar ? 'إضافة الآية $ayah' : 'Add ayah $ayah';
  String share_removeAyah(String ayah) =>
      _ar ? 'حذف الآية $ayah' : 'Remove ayah $ayah';
  String get share_backToOptions =>
      _ar ? 'العودة إلى الخيارات' : 'Back to the options';
  String get share_preparing =>
      _ar ? 'جارٍ تجهيز الفيديو' : 'Preparing the video';
  String get share_preparingHint => _ar
      ? 'يبقى التطبيق مفتوحًا حتى يكتمل التجهيز، ثم تُفتح نافذة المشاركة.'
      : 'The app stays open until this is ready, then the share window opens.';
  String get share_ready => _ar ? 'اكتمل تجهيز الفيديو' : 'The video is ready';
  String get share_cancelPreparing =>
      _ar ? 'إلغاء التجهيز' : 'Cancel preparing';
  String get share_stopQuestion =>
      _ar ? 'إيقاف تجهيز الفيديو؟' : 'Stop preparing the video?';
  String share_stopDetail(String percent) => _ar
      ? 'اكتمل $percent. إغلاق النافذة يوقف التجهيز، ولا يُحفظ ما اكتمل منه.'
      : '$percent is done. Closing stops the preparing, and the finished part is not kept.';
  String get share_keepPreparing =>
      _ar ? 'متابعة التجهيز' : 'Continue preparing';
  String get share_stopAndClose =>
      _ar ? 'إيقاف التجهيز وإغلاق النافذة' : 'Stop and close';
  String get share_prepareFailed =>
      _ar ? 'تعذّر تجهيز الفيديو' : 'The video could not be prepared';
  String get share_interrupted => _ar
      ? 'توقّف التجهيز عند الخروج من التطبيق. الآيات والخيارات باقية كما هي.'
      : 'Preparing stopped when the app was left. The ayat and options are unchanged.';
  String get share_kept => _ar
      ? 'الآيات والخيارات باقية كما هي.'
      : 'The ayat and options are unchanged.';
  String get qibla_right => _ar ? 'اليمين' : 'Right';
  String get qibla_left => _ar ? 'اليسار' : 'Left';
  String get qibla_behind => _ar ? 'الخلف' : 'Behind';
  String qibla_turnPhone(String degrees) => _ar
      ? 'تدوير الهاتف $degrees حتى يستقيم الخط'
      : 'Turn the phone $degrees until the line is straight';
  String get qibla_facing => _ar ? 'في اتجاه القبلة' : 'Facing the Qibla';
  String get qibla_facingBody => _ar
      ? 'الخط مستقيم والهاتف نحو مكة المكرمة'
      : 'The line is straight and the phone points to Makkah';
  String get qibla_calibrate => _ar ? 'معايرة' : 'Calibrate';
  String get qibla_calibrateBody => _ar
      ? 'البوصلة غير دقيقة الآن. تحريك الهاتف على مسار من حلقتين، كما في الرسم، يضبطها.'
      : 'The compass is not accurate now. Moving the phone along two loops, as drawn, corrects it.';
  String get qibla_restart =>
      _ar ? 'إعادة تشغيل البوصلة' : 'Restart the compass';
  String get qibla_stopped =>
      _ar ? 'توقفت قراءة البوصلة' : 'The compass stopped sending readings';
  String get qibla_noCompass =>
      _ar ? 'لا توجد بوصلة في هذا الهاتف' : 'This phone has no compass';
  String get qibla_noCompassBody => _ar
      ? 'الاتجاه محسوب من الموقع، وهو صحيح بلا بوصلة.'
      : 'The direction is calculated from the location and is correct without a compass.';
  String qibla_clockwise(String degrees) => _ar
      ? '$degrees من الشمال، مع عقارب الساعة'
      : '$degrees from north, clockwise';
  String get qibla_fromNorth => _ar ? 'من الشمال' : 'From north';
  String get qibla_toMakkah => _ar ? 'إلى مكة المكرمة' : 'To Makkah';
  String qibla_km(String count) => _ar ? '$count كم' : '$count km';
  String get qibla_from => _ar ? 'محسوب من' : 'Calculated from';
  String qibla_fromPlace(String place) =>
      _ar ? 'محسوب من $place' : 'Calculated from $place';
  String get qibla_needsLocation =>
      _ar ? 'القبلة تحتاج إلى موقع' : 'The Qibla needs a location';
  String get qibla_needsLocationBody => _ar
      ? 'يُحسب الاتجاه على الهاتف من الموقع وحده، ويبقى متاحًا بعد ذلك دون اتصال.'
      : 'The direction is calculated on the phone from the location alone and stays available offline.';
  String get qibla_north => _ar ? 'شمال' : 'North';
  String get qibla_northEast => _ar ? 'شمال شرقي' : 'North-east';
  String get qibla_east => _ar ? 'شرق' : 'East';
  String get qibla_southEast => _ar ? 'جنوب شرقي' : 'South-east';
  String get qibla_south => _ar ? 'جنوب' : 'South';
  String get qibla_southWest => _ar ? 'جنوب غربي' : 'South-west';
  String get qibla_west => _ar ? 'غرب' : 'West';
  String get qibla_northWest => _ar ? 'شمال غربي' : 'North-west';
  String get qibla_degreeOne => _ar ? 'درجة واحدة' : '1 degree';
  String get qibla_degreeTwo => _ar ? 'درجتان' : '2 degrees';
  String qibla_degreesFew(String count) =>
      _ar ? '$count درجات' : '$count degrees';
  String qibla_degreesMany(String count) =>
      _ar ? '$count درجة' : '$count degrees';
  String qibla_drawnRight(String degrees) => _ar
      ? 'القبلة على بُعد $degrees إلى اليمين من اتجاه الهاتف'
      : 'The Qibla is $degrees to the right of the phone';
  String qibla_drawnLeft(String degrees) => _ar
      ? 'القبلة على بُعد $degrees إلى اليسار من اتجاه الهاتف'
      : 'The Qibla is $degrees to the left of the phone';
  String get qibla_drawnFacing => _ar
      ? 'الخط مستقيم، والقبلة أمام الهاتف'
      : 'The line is straight and the Qibla is ahead of the phone';
  String get qibla_drawnLoops => _ar
      ? 'مسار من حلقتين متصلتين يتحرّك عليه الهاتف'
      : 'A path of two joined loops for the phone to follow';
  String get qibla_drawnNothing =>
      _ar ? 'لا اتجاه معروف بلا موقع' : 'No known direction without a location';
  String qibla_drawnBearing(String degrees, String side) =>
      _ar ? 'القبلة عند $degrees، $side' : 'The Qibla is at $degrees, $side';
  String search_onPage(String page) => _ar ? 'صفحة $page' : 'page $page';
  String search_inJuz(String juz) => _ar ? 'الجزء $juz' : 'juz $juz';
  String get pick_hint =>
      _ar ? 'لمس آية ينقل أقرب طرف' : 'Touching an ayah moves the nearest end';
  String get pick_oneSurah =>
      _ar ? 'المقطع داخل سورة واحدة' : 'The passage stays in one surah';
  String get pick_cancel => _ar ? 'إلغاء التحديد' : 'Cancel the choice';
  String get pick_inside => _ar ? 'داخل المقطع' : 'Inside the passage';
}
