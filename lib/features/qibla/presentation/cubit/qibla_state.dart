part of 'qibla_cubit.dart';

enum QiblaCompass { waiting, turning, aligned, inaccurate, stopped, missing }

final class QiblaState extends Equatable {
  const QiblaState({
    this.direction,
    this.compass = QiblaCompass.waiting,
    this.turn = 0,
  });

  final QiblaDirection? direction;
  final QiblaCompass compass;
  final int turn;

  bool get isAligned => compass == QiblaCompass.aligned;

  bool get isBehind => turn.abs() > 150;

  @override
  List<Object?> get props => [direction, compass, turn];
}
