part of 'test_adhan_cubit.dart';

enum TestAdhanPhase {
  waiting,
  sounding,
  arrived,
  missing,
  cancelled,
  blocked,
  failed,
}

class TestAdhanState extends Equatable {
  const TestAdhanState({
    this.prayer = PrayerName.dhuhr,
    this.phase = TestAdhanPhase.waiting,
    this.secondsLeft = TestAdhanCubit.seconds,
  });

  final PrayerName prayer;
  final TestAdhanPhase phase;
  final int secondsLeft;

  bool get isWaiting => phase == TestAdhanPhase.waiting;
  bool get isRunning => isWaiting || phase == TestAdhanPhase.sounding;

  TestAdhanState copyWith({TestAdhanPhase? phase, int? secondsLeft}) =>
      TestAdhanState(
        prayer: prayer,
        phase: phase ?? this.phase,
        secondsLeft: secondsLeft ?? this.secondsLeft,
      );

  @override
  List<Object?> get props => [prayer, phase, secondsLeft];
}
