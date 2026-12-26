import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/notifications/prayer_notification_scheduler.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/utils/place_wording.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/onboarding/presentation/pages/widgets/adhan_step.dart';
import 'package:quran_app/features/onboarding/presentation/pages/widgets/language_step.dart';
import 'package:quran_app/features/onboarding/presentation/pages/widgets/place_step.dart';
import 'package:quran_app/features/onboarding/presentation/pages/widgets/setup_frame.dart';
import 'package:quran_app/features/onboarding/presentation/pages/widgets/setup_step.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  static const _place = 1;
  static const _adhan = 2;

  final _nameKey = GlobalKey();
  late int _step = _settings.state.settingsModel.setupStep;
  bool _askedPlace = false;
  bool _askedAlerts = false;
  bool _showsExact = false;
  bool _asking = false;
  bool _leaving = false;

  SettingsCubit get _settings => context.read<SettingsCubit>();
  LocationCubit get _location => context.read<LocationCubit>();
  ReliabilityCubit get _alerts => context.read<ReliabilityCubit>();

  void _go(int step) {
    if (step == _step) return;
    _settings.updateSetupStep(step);
    setState(() {
      _step = step;
      _askedPlace = false;
      _askedAlerts = false;
      _showsExact = false;
    });
    _readFrom(_nameKey);
  }

  void _readFrom(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      key.currentContext?.findRenderObject()?.sendSemanticsEvent(
        const FocusSemanticEvent(),
      );
    });
  }

  void _finish() {
    if (_leaving) return;
    _leaving = true;
    _settings.completeOnboarding();
    context.go(AppRouter.homePath);
  }

  void _finishWithoutAlerts() {
    _settings.applyAlertToAll(enabled: false);
    _finish();
  }

  Future<void> _findPlace() async {
    final issue = _location.state.issue;
    if (!_askedPlace &&
        (issue == LocationIssue.serviceOff || issue == LocationIssue.blocked)) {
      return setState(() => _askedPlace = true);
    }
    await _location.requestAndRefresh();
    if (mounted && _step == _place) setState(() => _askedPlace = true);
  }

  Future<void> _chooseCity() async {
    final chosen = await context.push(AppRouter.cityPath);
    if (chosen == true && mounted && _step == _place) _go(_adhan);
  }

  void _onPlaceFound(LocationState state) {
    if (_step != _place) return;
    final s = PendingS.of(context);
    SemanticsService.sendAnnouncement(
      View.of(context),
      state.saved!.cityIn(context) ?? s.setup_isSet,
      Directionality.of(context),
    );
    if (ModalRoute.of(context)?.isCurrent ?? true) _go(_adhan);
  }

  Future<void> _turnOnAlerts() async {
    setState(() => _asking = true);
    try {
      await sl<PrayerNotificationScheduler>().requestNotificationsPermission();
    } catch (error) {
      debugPrint('Notification permission failed: $error');
    }
    if (!mounted) return;
    await _alerts.load();
    if (!mounted) return;
    final status = _alerts.state;
    final needsExact = status.known?.exactAlarmsAllowed == false;
    if (!status.blocked && !needsExact) return _finish();
    setState(() {
      _asking = false;
      _askedAlerts = true;
      _showsExact = !status.blocked;
    });
  }

  PrayerSound? _soundOf(SettingsState state) {
    final alert = state.settingsModel.prayerAlerts[PrayerName.fajr];
    return alert != null && alert.enabled ? alert.sound : null;
  }

  String? _placeAnswer(PendingS s, LocationState place) {
    if (place.finding) return s.setup_isFinding;
    if (place.saved case final saved?) {
      return saved.cityIn(context) ?? s.setup_isSet;
    }
    if (_step == _place && !_askedPlace) return null;
    return switch (place.issue) {
      _ when _step == 0 => null,
      LocationIssue.denied ||
      LocationIssue.blocked when _askedPlace => s.setup_isDenied,
      _ => s.setup_isNotSet,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final settings = context.watch<SettingsCubit>().state;
    final place = context.watch<LocationCubit>().state;
    final alerts = context.watch<ReliabilityCubit>().state;
    final timesWait = context.select(
      (PrayerDayCubit c) => c.state.waitsForConnection,
    );
    final sound = _soundOf(settings);
    final blocked = _askedAlerts && sound != null && alerts.blocked;
    final exactAllowed = alerts.known?.exactAlarmsAllowed != false;
    _showsExact =
        _showsExact ||
        (_askedAlerts && sound != null && !blocked && !exactAllowed);
    final SetupStep step = switch (_step) {
      _place => PlaceStep(
        state: place,
        asked: _askedPlace,
        onFind: _findPlace,
        onChooseCity: _chooseCity,
        onContinue: () => _go(_adhan),
        onSkip: () {
          _location.stopFinding();
          _go(_adhan);
        },
      ),
      _adhan => AdhanStep(
        sound: sound,
        hasPlace: place.saved != null || place.finding,
        timesWait: place.saved != null && timesWait,
        asking: _asking,
        stage: _showsExact && !blocked && sound != null
            ? AdhanStage.exact
            : blocked
            ? AdhanStage.blocked
            : _askedAlerts
            ? AdhanStage.allowed
            : AdhanStage.choice,
        exactAllowed: exactAllowed,
        onChoose: (sound) =>
            _settings.applyAlertToAll(enabled: sound != null, sound: sound),
        onTurnOn: _turnOnAlerts,
        onFinish: _finish,
        onSkip: _finishWithoutAlerts,
        onOpenSettings: _alerts.openSettings,
      ),
      _ => LanguageStep(
        arabic: settings.settingsModel.isArabic,
        onChoose: (arabic) => _settings.updateSettings(isArabic: arabic),
        onContinue: () => _go(_place),
        onSkip: () {
          _location.stopFinding();
          _finishWithoutAlerts();
        },
      ),
    };
    return BlocListener<LocationCubit, LocationState>(
      listenWhen: (prev, curr) => prev.saved == null && curr.saved != null,
      listener: (_, state) => _onPlaceFound(state),
      child: PopScope(
        canPop: _step == 0,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _go(_step - 1);
        },
        child: SetupFrame(
          index: _step,
          step: step,
          nameKey: _nameKey,
          onBack: _step == 0 ? null : () => _go(_step - 1),
          answers: [
            LanguageStep.nameOf(arabic: settings.settingsModel.isArabic),
            _placeAnswer(s, place),
            if (_step != _adhan || !_askedAlerts || sound == null)
              null
            else if (blocked)
              s.setup_isDenied
            else
              sound == PrayerSound.adhan ? s.alert_adhan : s.alert_tone,
          ],
        ),
      ),
    );
  }
}
