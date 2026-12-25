import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late String routes;

  setUpAll(() {
    routes = File('lib/config/router/app_routes.dart').readAsStringSync();
  });

  group('route transitions', () {
    test('go_transitions is used by setup and _fadePage only', () {
      expect(RegExp(r'GoTransitions\.').allMatches(routes).length, 2);
    });

    test('every route but setup builds its page with _fadePage', () {
      final all = RegExp(r'GoRoute\(').allMatches(routes).length;
      final faded = RegExp(
        r'pageBuilder: _(?:fade|docked)Page\(',
      ).allMatches(routes).length;
      expect(faded, all - 1);
    });

    test('_fadePage is a 200 ms easeInOut fade', () {
      final helper = routes.substring(routes.indexOf('_fadePage({'));
      expect(helper, contains('GoTransitions.fade'));
      expect(helper, contains('Curves.easeInOut'));
      expect(helper, contains('Duration(milliseconds: 200)'));
    });
  });

  test('the four sections open in order, اليوم first', () {
    final branches = routes.split('StatefulShellBranch(').skip(1);
    expect(
      [
        for (final branch in branches)
          RegExp(r'path: AppRouter\.(\w+),').firstMatch(branch)!.group(1),
      ],
      ['homePath', 'surahListPath', 'adhkarPath', 'booksPath'],
    );
  });

  test('the reciters opened from a tab keep the tabs', () {
    final [_, today, mushaf, ...] = routes.split('StatefulShellBranch(');
    expect(today, contains('path: AppRouter.settingsRecitersPath,'));
    expect(mushaf, contains('path: AppRouter.recitationsRecitersPath,'));
  });

  test('no player bar sits under the thumb in a counting session', () {
    final route = routes.substring(
      routes.indexOf('path: AppRouter.adhkarSessionPath,'),
    );
    final body = route.substring(0, route.indexOf('GoRoute('));
    expect(body, contains('_fadePage('));
    expect(body, isNot(contains('_dockedPage(')));
  });

  test('the mushaf path builds the one scope that provides TafsirCubit', () {
    final route = routes.substring(
      routes.indexOf('path: AppRouter.mushafPath,'),
    );
    final body = route.substring(0, route.indexOf('GoRoute('));
    expect(body, contains('_mushafScope(state)'));
    final scope = routes.substring(routes.indexOf('Widget _mushafScope'));
    expect(scope, contains('sl<MushafCubit>'));
    expect(scope, contains('sl<TafsirCubit>'));
  });
}
