import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/domain/usecases/check_location_access.dart';
import 'package:quran_app/features/home/domain/usecases/choose_city.dart';
import 'package:quran_app/features/home/domain/usecases/get_saved_location.dart';
import 'package:quran_app/features/home/domain/usecases/open_location_settings_for.dart';
import 'package:quran_app/features/home/domain/usecases/refresh_location.dart';
import 'package:quran_app/features/home/domain/usecases/request_location_access.dart';
import 'package:quran_app/features/home/presentation/cubit/location_request_result.dart';
import 'package:quran_app/features/home/presentation/utils/location_issue_mapping.dart';

part 'location_state.dart';

class LocationCubit extends Cubit<LocationState> {
  LocationCubit({
    required GetSavedLocation getSavedLocation,
    required CheckLocationAccess checkLocationAccess,
    required RefreshLocation refreshLocation,
    required RequestLocationAccess requestLocationAccess,
    required OpenLocationSettingsFor openLocationSettingsFor,
    required ChooseCity chooseCity,
    DateTime Function()? now,
    bool startAutomatically = true,
  }) : _checkLocationAccess = checkLocationAccess,
       _refreshLocation = refreshLocation,
       _requestLocationAccess = requestLocationAccess,
       _openLocationSettingsFor = openLocationSettingsFor,
       _chooseCity = chooseCity,
       _now = now ?? DateTime.now,
       super(LocationState(saved: getSavedLocation())) {
    if (startAutomatically) {
      _lifecycle = AppLifecycleListener(onResume: refresh);
      refresh();
    }
  }

  static const _unavailableWindow = Duration(minutes: 5);
  static const _successWindow = Duration(minutes: 30);
  static const _fillInWindow = Duration(hours: 6);

  final CheckLocationAccess _checkLocationAccess;
  final RefreshLocation _refreshLocation;
  final RequestLocationAccess _requestLocationAccess;
  final OpenLocationSettingsFor _openLocationSettingsFor;
  final ChooseCity _chooseCity;
  final DateTime Function() _now;

  AppLifecycleListener? _lifecycle;
  Future<Either<Failure, Location>>? _inFlight;
  bool _inFlightFillsIn = false;
  Future<Either<Failure, Location>>? _grantRefresh;
  Future<void>? _accessCheck;
  Future<LocationIssue?>? _accessRequest;
  Future<LocationRequestResult>? _userRequest;
  DateTime? _lastRefreshAt;
  DateTime? _lastFillInAt;
  bool _blockedFromRequest = false;
  bool _stopped = false;

  Future<void> refresh() =>
      _inFlight ??
      (_isDue
          ? _refreshNow(allowNameFillIn: _isFillInDue)
          : Future<void>.value());

  Future<bool> chooseCity(Location city) async {
    final result = await _chooseCity(city);
    if (!isClosed) {
      result.fold((_) {}, (location) => emit(state.copyWith(saved: location)));
    }
    return result.isRight();
  }

  void stopFinding() {
    _stopped = true;
    if (state.finding) emit(state.copyWith());
  }

  Future<LocationIssue?> requestAccess() => _accessRequest ??= _requestAccess();

  Future<LocationRequestResult> requestAndRefresh() =>
      _userRequest ??= _requestAndRefresh();

  bool get _isDue {
    final lastRefreshAt = _lastRefreshAt;
    if (lastRefreshAt == null) return true;
    final window = switch (state.issue) {
      null => _successWindow,
      LocationIssue.unavailable => _unavailableWindow,
      _ => Duration.zero,
    };
    return _now().difference(lastRefreshAt) >= window;
  }

  bool get _isFillInDue {
    final lastFillInAt = _lastFillInAt;
    return lastFillInAt == null ||
        _now().difference(lastFillInAt) >= _fillInWindow;
  }

  Future<Either<Failure, Location>> _refreshNow({
    required bool allowNameFillIn,
    bool replaceChosen = false,
  }) {
    final running = _inFlight;
    if (running != null) {
      if (!allowNameFillIn) return running;
      return _fillInAfter(
        running,
        joinedFillsIn: _inFlightFillsIn,
        replaceChosen: replaceChosen,
      );
    }
    final saved = state.saved;
    if (allowNameFillIn && saved != null && !saved.hasCityName) {
      _lastFillInAt = _now();
    }
    _inFlightFillsIn = allowNameFillIn;
    return _inFlight = _runRefresh(
      allowNameFillIn: allowNameFillIn,
      replaceChosen: replaceChosen,
    );
  }

  Future<Either<Failure, Location>> _fillInAfter(
    Future<Either<Failure, Location>> running, {
    required bool joinedFillsIn,
    required bool replaceChosen,
  }) async {
    final result = await running;
    if (isClosed) return result;
    final needsAnother = result.fold(
      (failure) => issueFrom(failure) != LocationIssue.unavailable,
      (location) =>
          (replaceChosen && location.byHand) ||
          (!joinedFillsIn && !location.hasCityName),
    );
    if (!needsAnother) return result;
    return _refreshNow(allowNameFillIn: true, replaceChosen: replaceChosen);
  }

  Future<Either<Failure, Location>> _runRefresh({
    required bool allowNameFillIn,
    required bool replaceChosen,
  }) async {
    _stopped = false;
    try {
      final access = await (_accessCheck = _applyCheck());
      final accessFailure = access.fold((failure) => failure, (_) => null);
      if (accessFailure == null && !isClosed && state.saved == null) {
        emit(state.copyWith(finding: true));
      }
      final result = accessFailure != null || isClosed
          ? left<Failure, Location>(
              accessFailure ??
                  UnknownFailure(PendingS.current.failure_unexpected),
            )
          : await _refreshLocation(
              RefreshLocationParams(
                allowNameFillIn: allowNameFillIn,
                replaceChosen: replaceChosen,
                isWanted: () => !_stopped,
              ),
            );
      if (accessFailure == null && !isClosed && !_stopped) {
        result.fold(
          (failure) => _applyIssue(issueFrom(failure)),
          (location) => emit(state.copyWith(saved: location)),
        );
      }
      return result;
    } finally {
      _lastRefreshAt = _now();
      _inFlight = null;
    }
  }

  Future<Either<Failure, Unit>> _applyCheck() async {
    final result = await _checkLocationAccess(NoParams());
    _accessCheck = null;
    if (isClosed) return result;
    result.fold(
      (failure) => _applyIssue(issueFrom(failure)),
      (_) => _applyIssue(null),
    );
    return result;
  }

  void _applyIssue(LocationIssue? issue) {
    if (issue == LocationIssue.denied && _blockedFromRequest) return;
    _blockedFromRequest = false;
    emit(
      issue == null
          ? state.copyWith(clearIssue: true)
          : state.copyWith(issue: issue),
    );
  }

  Future<LocationIssue?> _requestAccess() async {
    try {
      await _accessCheck;
      final result = await _requestLocationAccess(NoParams());
      final failure = result.fold((failure) => failure, (_) => null);
      if (failure != null) {
        final issue = issueFrom(failure);
        _blockedFromRequest = issue == LocationIssue.blocked;
        if (!isClosed) emit(state.copyWith(issue: issue));
        return issue;
      }
      _blockedFromRequest = false;
      if (!isClosed) {
        emit(state.copyWith(clearIssue: true));
        _grantRefresh = _refreshNow(allowNameFillIn: true, replaceChosen: true);
      }
      return null;
    } finally {
      _accessRequest = null;
    }
  }

  Future<LocationRequestResult> _requestAndRefresh() async {
    try {
      final running = _inFlight;
      if (running != null) {
        if (_stopped) {
          _stopped = false;
          if (state.saved == null) emit(state.copyWith(finding: true));
        }
        final joined = await running;
        if (isClosed) return LocationRequestResult.failed;
        final location = joined.fold((_) => null, (location) => location);
        if (location != null && !location.byHand) {
          if (location.hasCityName) return LocationRequestResult.refreshed;
          return _outcome(await _refreshNow(allowNameFillIn: true));
        }
      }
      return await _actOnState();
    } finally {
      _userRequest = null;
    }
  }

  Future<LocationRequestResult> _actOnState() async {
    return switch (state.issue) {
      final issue? && (LocationIssue.blocked || LocationIssue.serviceOff) =>
        await _openSettings(issue),
      LocationIssue.denied => await _requestThenRefresh(),
      _ when state.saved == null => await _requestThenRefresh(),
      _ => _outcome(
        await _refreshNow(allowNameFillIn: true, replaceChosen: true),
      ),
    };
  }

  Future<LocationRequestResult> _requestThenRefresh() async {
    final issue = await requestAccess();
    if (isClosed) return LocationRequestResult.failed;
    return switch (issue) {
      null => _outcome(await _takeGrantRefresh()),
      LocationIssue.serviceOff => await _openSettings(LocationIssue.serviceOff),
      LocationIssue.denied ||
      LocationIssue.blocked => LocationRequestResult.notAllowed,
      LocationIssue.unavailable => LocationRequestResult.failed,
    };
  }

  Future<Either<Failure, Location>> _takeGrantRefresh() {
    final grant =
        _grantRefresh ??
        _refreshNow(allowNameFillIn: true, replaceChosen: true);
    _grantRefresh = null;
    return grant;
  }

  Future<LocationRequestResult> _openSettings(LocationIssue issue) async {
    final result = await _openLocationSettingsFor(issue);
    if (result.isLeft()) return LocationRequestResult.failed;
    _blockedFromRequest = false;
    return LocationRequestResult.openedSettings;
  }

  LocationRequestResult _outcome(Either<Failure, Location> result) =>
      result.isRight()
      ? LocationRequestResult.refreshed
      : LocationRequestResult.failed;

  @override
  Future<void> close() {
    _lifecycle?.dispose();
    _lifecycle = null;
    return super.close();
  }
}
