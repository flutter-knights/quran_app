import 'dart:async';

import '../../../domain/entities/last_read.dart';

class LastReadSaver {
  LastReadSaver({
    required this.readCurrent,
    required this.readStored,
    required this.persist,
    required bool guarded,
    this.now = DateTime.now,
    this.debounce = const Duration(milliseconds: 800),
  }) : _guarded = guarded,
       _known = readStored()?.updatedAt;

  final LastRead Function() readCurrent;
  final LastRead? Function() readStored;
  final Future<void> Function(LastRead) persist;
  final DateTime Function() now;
  final Duration debounce;

  bool _guarded;
  bool get guarded => _guarded;

  Timer? _timer;
  DateTime? _known;
  bool _changed = false;

  void _write() {
    final c = readCurrent();
    final at = now();
    _known = at;
    _changed = false;
    persist(LastRead(page: c.page, ayah: c.ayah, updatedAt: at));
  }

  void schedule() {
    if (_guarded) return;
    _changed = true;
    _timer?.cancel();
    _timer = Timer(debounce, flush);
  }

  void flush() {
    _timer?.cancel();
    if (!_guarded && (_changed || !_overtaken)) _write();
  }

  bool get _overtaken {
    final stored = readStored()?.updatedAt;
    final known = _known;
    return stored != null && (known == null || stored.isAfter(known));
  }

  void touch() => _changed = true;

  void onManualTurn() => _guarded = false;

  void onJump() {
    if (_timer?.isActive ?? false) flush();
    _guarded = true;
  }

  void dispose() => _timer?.cancel();
}
