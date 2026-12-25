import 'package:equatable/equatable.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/domain/entities/reliability_status.dart';

sealed class ReliabilityState extends Equatable {
  const ReliabilityState();

  ReliabilityStatus? get known => null;

  bool get blocked => known?.notificationsEnabled == false;

  bool delivers(PrayerSound sound) =>
      !blocked && known?.blockedChannelOf(sound) == null;

  @override
  List<Object?> get props => const [];
}

final class ReliabilityLoading extends ReliabilityState {
  const ReliabilityLoading();
}

final class ReliabilityLoaded extends ReliabilityState {
  final ReliabilityStatus status;

  const ReliabilityLoaded(this.status);

  @override
  ReliabilityStatus get known => status;

  @override
  List<Object?> get props => [status];
}

final class ReliabilityUnavailable extends ReliabilityState {
  const ReliabilityUnavailable();
}
