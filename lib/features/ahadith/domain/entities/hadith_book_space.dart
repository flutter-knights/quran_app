import 'package:equatable/equatable.dart';

class HadithBookSpace extends Equatable {
  const HadithBookSpace({
    required this.bookSlug,
    required this.bytes,
    required this.texts,
    required this.complete,
  });

  final String bookSlug;
  final int bytes;
  final int texts;
  final bool complete;

  @override
  List<Object?> get props => [bookSlug, bytes, texts, complete];
}
