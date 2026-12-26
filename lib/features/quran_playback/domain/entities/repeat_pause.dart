enum RepeatPause {
  none,
  threeSeconds(Duration(seconds: 3)),
  fiveSeconds(Duration(seconds: 5)),
  ayahLength;

  const RepeatPause([this.fixed]);

  final Duration? fixed;

  Duration lengthFor({required Duration? ayah, required double speed}) =>
      fixed == null ? ayah ?? Duration.zero : fixed! * speed;
}
