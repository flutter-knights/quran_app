enum SleepTimer {
  minutes15(Duration(minutes: 15)),
  minutes30(Duration(minutes: 30)),
  minutes45(Duration(minutes: 45)),
  hour(Duration(hours: 1)),
  endOfSurah;

  const SleepTimer([this.length]);

  final Duration? length;
}
