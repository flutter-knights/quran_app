import 'dart:async';

import '../../../../core/utils/screen_wake.dart';

class SessionWake {
  SessionWake(this._screen);

  static const _idleAfter = Duration(minutes: 5);

  final ScreenWake _screen;
  Timer? _idle;

  void touched() {
    if (_idle?.isActive != true) _screen.hold(this, on: true);
    _idle?.cancel();
    _idle = Timer(_idleAfter, () => _screen.hold(this, on: false));
  }

  void release() {
    _idle?.cancel();
    _screen.hold(this, on: false);
  }
}
