part of 'hadith_page_cubit.dart';

class HadithPageState extends Equatable {
  const HadithPageState({
    required this.number,
    this.entry,
    this.hadith,
    this.loading = false,
    this.failure,
    this.movingTo,
    this.missed,
  });

  final String number;
  final HadithEntry? entry;
  final Hadith? hadith;
  final bool loading;
  final Failure? failure;
  final HadithEntry? movingTo;
  final ({HadithEntry entry, Failure failure})? missed;

  @override
  List<Object?> get props => [
    number,
    entry,
    hadith,
    loading,
    failure,
    movingTo,
    missed,
  ];
}
