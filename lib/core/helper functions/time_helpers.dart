final _clock = RegExp(r'(?:^|T)(\d\d:\d\d)');
final _offset = RegExp(r'([+-])(\d\d):?(\d\d)$');

extension StringTimes on String {
  String clockTime() =>
      _clock.firstMatch(this)?[1] ??
      (throw FormatException('not a time', this));

  int? utcOffset() {
    final found = _offset.firstMatch(this);
    if (found == null) return null;
    final minutes = int.parse(found[2]!) * 60 + int.parse(found[3]!);
    return found[1] == '-' ? -minutes : minutes;
  }

  DateTime gregorianDate() {
    final parts = split('-');
    return DateTime(
      int.parse(parts[2]),
      int.parse(parts[1]),
      int.parse(parts[0]),
    );
  }
}
