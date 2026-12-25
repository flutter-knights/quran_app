import 'dart:async';

import '../../../domain/entities/last_read.dart';

class LastReadSaver {
  LastReadSaver({
    required this.readCurrent,
    required this.persist,
    required bool guarded,
    this.now = DateTime.now,
    this.debounce = const Duration(milliseconds: 800),
  }) : _guarded = guarded;

  final LastRead Function() readCurrent;
  final Future<void> Function(LastRead) persist;
  final DateTime Function() now;
  final Duration debounce;

  bool _guarded;
  bool get guarded => _guarded;

  Timer? _timer;

  void _write() {
    final c = readCurrent();
    persist(LastRead(page: c.page, ayah: c.ayah, updatedAt: now()));
  }

  void schedule() {
    if (_guarded) return;
    _timer?.cancel();
    _timer = Timer(debounce, flush);
  }

  void flush() {
    _timer?.cancel();
    if (!_guarded) _write();
  }

  void onManualTurn() => _guarded = false;

  void onJump() {
    if (_timer?.isActive ?? false) flush();
    _guarded = true;
  }

  void dispose() => _timer?.cancel();
}
