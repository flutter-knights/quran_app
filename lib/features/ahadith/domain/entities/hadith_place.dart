import 'package:equatable/equatable.dart';

class HadithPlace extends Equatable {
  const HadithPlace({
    required this.bookSlug,
    required this.kitabId,
    required this.number,
  });

  final String bookSlug;
  final int kitabId;
  final String number;

  @override
  List<Object?> get props => [bookSlug, kitabId, number];
}
