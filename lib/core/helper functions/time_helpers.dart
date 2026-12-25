final _offset = RegExp(r'([+-])(\d\d):?(\d\d)$');

extension StringTimes on String {
  String clockTime() {
    final date = indexOf('T');
    return date < 0
        ? split(' ').first
        : substring(date + 1).split(':').take(2).join(':');
  }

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
