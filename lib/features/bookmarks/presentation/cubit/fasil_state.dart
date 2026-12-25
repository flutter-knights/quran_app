import 'package:equatable/equatable.dart';

import '../../domain/entities/fasil_slot.dart';
import '../../domain/entities/place.dart';

class FasilState extends Equatable {
  const FasilState({
    this.slots = const {},
    this.idle = const {},
    this.loaded = false,
    this.loadFailed = false,
    this.error,
  });

  final Map<FasilSlot, Place> slots;
  final Map<FasilSlot, Place> idle;
  final bool loaded;
  final bool loadFailed;
  final String? error;

  bool get loading => !loaded && !loadFailed;

  String? nameOf(FasilSlot slot) => (slots[slot] ?? idle[slot])?.name;

  FasilState copyWith({
    Map<FasilSlot, Place>? slots,
    Map<FasilSlot, Place>? idle,
    bool? loaded,
    bool? loadFailed,
    String? error,
    bool clearError = false,
  }) => FasilState(
    slots: slots ?? this.slots,
    idle: idle ?? this.idle,
    loaded: loaded ?? this.loaded,
    loadFailed: loadFailed ?? this.loadFailed,
    error: clearError ? null : error ?? this.error,
  );

  @override
  List<Object?> get props => [slots, idle, loaded, loadFailed, error];
}
