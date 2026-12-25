part of 'kitab_reader_cubit.dart';

class KitabReaderState extends Equatable {
  const KitabReaderState({
    required this.entries,
    this.grade,
    this.anchor = 0,
    this.start = 0,
    this.end = 0,
    this.texts = const {},
    this.loading = false,
    this.failure,
    this.loadingBefore = false,
    this.failureBefore,
    this.opening = 0,
  });

  final List<HadithEntry> entries;
  final HadithStatus? grade;
  final int anchor;
  final int start;
  final int end;
  final Map<String, Hadith> texts;
  final bool loading;
  final Failure? failure;
  final bool loadingBefore;
  final Failure? failureBefore;
  final int opening;

  bool get isEmpty => entries.isEmpty;
  bool get hasTexts => end > start;
  bool get reachedEnd => end == entries.length;
  bool get reachedStart => start == 0;

  KitabReaderState copyWith({
    int? start,
    int? end,
    Map<String, Hadith>? texts,
    bool? loading,
    Failure? Function()? failure,
    bool? loadingBefore,
    Failure? Function()? failureBefore,
  }) => KitabReaderState(
    entries: entries,
    grade: grade,
    anchor: anchor,
    opening: opening,
    start: start ?? this.start,
    end: end ?? this.end,
    texts: texts ?? this.texts,
    loading: loading ?? this.loading,
    failure: failure == null ? this.failure : failure(),
    loadingBefore: loadingBefore ?? this.loadingBefore,
    failureBefore: failureBefore == null ? this.failureBefore : failureBefore(),
  );

  @override
  List<Object?> get props => [
    entries,
    grade,
    anchor,
    opening,
    start,
    end,
    texts,
    loading,
    failure,
    loadingBefore,
    failureBefore,
  ];
}
