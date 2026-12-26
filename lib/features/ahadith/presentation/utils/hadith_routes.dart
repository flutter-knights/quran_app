import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';

class KitabArgs extends Equatable {
  const KitabArgs({
    required this.bookSlug,
    this.kitabId,
    this.number,
    this.grade,
  });

  final String bookSlug;
  final int? kitabId;
  final String? number;
  final HadithStatus? grade;

  @override
  List<Object?> get props => [bookSlug, kitabId, number, grade];
}

class HadithArgs extends Equatable {
  const HadithArgs({
    required this.bookSlug,
    required this.number,
    this.hadith,
    this.grade,
    this.reading = false,
  });

  factory HadithArgs.from(Object? extra) => switch (extra) {
    final HadithArgs args => args,
    ({Hadith hadith, String bookSlug}) old => HadithArgs(
      bookSlug: old.bookSlug,
      number: old.hadith.hadithNumber,
      hadith: old.hadith,
    ),
    ({String bookSlug, String number}) place => HadithArgs(
      bookSlug: place.bookSlug,
      number: place.number,
    ),
    _ => throw ArgumentError.value(extra, 'extra', 'not a hadith'),
  };

  final String bookSlug;
  final String number;
  final Hadith? hadith;
  final HadithStatus? grade;
  final bool reading;

  @override
  List<Object?> get props => [bookSlug, number, hadith, grade, reading];
}

class HadithSearchScope extends Equatable {
  const HadithSearchScope(this.bookSlug);

  final String bookSlug;

  @override
  List<Object?> get props => [bookSlug];
}

void openHadithContents(BuildContext context, String bookSlug) =>
    _openInTab(context, AppRouter.ahadithPath, bookSlug);

void openSavedHadith(BuildContext context) =>
    _openInTab(context, AppRouter.savedHadithPath);

void _openInTab(BuildContext context, String path, [String? extra]) {
  final router = GoRouter.of(context);
  final delegate = router.routerDelegate;
  List<RouteMatchBase> pages() => delegate.currentConfiguration.matches;
  while (pages().length > 1 && pages().last is! ShellRouteMatch) {
    final before = pages().length;
    delegate.navigatorKey.currentState?.pop();
    if (pages().length == before) break;
  }
  final top = delegate.state;
  if (top.matchedLocation == path && top.extra == extra) return;
  router.push(path, extra: extra);
}

void searchHadith(BuildContext context, [String? bookSlug]) => context.push(
  AppRouter.searchPath,
  extra: bookSlug == null ? null : HadithSearchScope(bookSlug),
);
