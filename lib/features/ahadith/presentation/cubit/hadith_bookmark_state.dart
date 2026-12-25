import 'package:equatable/equatable.dart';

import '../../../../core/errors/failure.dart';
import '../../domain/entities/hadith.dart';
import '../../domain/entities/hadith_bookmark.dart';

class HadithBookmarkState extends Equatable {
  const HadithBookmarkState({
    this.bookmarks = const {},
    this.texts = const {},
    this.withoutText = const {},
    this.loaded = false,
    this.error,
  });

  final Set<HadithBookmark> bookmarks;
  final Map<HadithBookmark, Hadith> texts;
  final Map<HadithBookmark, Failure?> withoutText;
  final bool loaded;
  final String? error;

  bool contains(HadithBookmark bookmark) => bookmarks.contains(bookmark);

  HadithBookmarkState copyWith({
    Set<HadithBookmark>? bookmarks,
    Map<HadithBookmark, Hadith>? texts,
    Map<HadithBookmark, Failure?>? withoutText,
    bool? loaded,
    String? error,
  }) => HadithBookmarkState(
    bookmarks: bookmarks ?? this.bookmarks,
    texts: texts ?? this.texts,
    withoutText: withoutText ?? this.withoutText,
    loaded: loaded ?? this.loaded,
    error: error,
  );

  @override
  List<Object?> get props => [
    bookmarks.toList(),
    texts,
    withoutText,
    loaded,
    error,
  ];
}
