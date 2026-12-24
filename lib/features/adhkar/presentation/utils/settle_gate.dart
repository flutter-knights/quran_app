import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/dhikr.dart';

typedef SettleRule = ({Duration wait, bool restarts});

const quietAfterTouches = (wait: Duration(milliseconds: 700), restarts: true);
const fixedBeforeButtons = (wait: Duration(milliseconds: 700), restarts: false);

SettleRule settleAfter(
  Dhikr finished,
  Dhikr? next, {
  required bool nextComplete,
}) => next != null && next.count > 1 && !nextComplete
    ? (wait: const Duration(milliseconds: 400), restarts: false)
    : finished.count == 1
    ? (wait: const Duration(milliseconds: 350), restarts: true)
    : quietAfterTouches;

class SettleGate {
  bool _accepting = true;
  Object _round = Object();
  Timer? _timer;
  SettleRule? _rule;
  VoidCallback? _then;

  bool get accepting => _accepting;

  Object? press() => _accepting ? _round : null;

  bool release(Object? press) => _accepting && identical(press, _round);

  void settle(SettleRule rule, VoidCallback then) {
    hold();
    _rule = rule;
    _then = then;
    _start();
  }

  void touched() {
    if (_rule?.restarts ?? false) _start();
  }

  void hold() {
    _timer?.cancel();
    _rule = null;
    _accepting = false;
  }

  void ready() {
    hold();
    _accepting = true;
    _round = Object();
  }

  void cancel() {
    if (_rule != null) ready();
  }

  void dispose() => _timer?.cancel();

  void _start() {
    _timer?.cancel();
    _timer = Timer(_rule!.wait, () {
      _rule = null;
      _then!();
    });
  }
}
