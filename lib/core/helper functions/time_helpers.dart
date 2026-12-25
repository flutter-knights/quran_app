extension StringTimes on String {
  String removeTimeZone() {
    return split(' ').first;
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
