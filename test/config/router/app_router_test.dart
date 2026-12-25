import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('route transitions', () {
    late String router;

    setUpAll(() {
      router = File(
        'lib/config/router/app_router.dart',
      ).readAsStringSync().replaceAll(RegExp(r'//[^\n]*'), '');
    });

    test('go_transitions is used by the two entry routes and _fadePage', () {
      expect(RegExp(r'GoTransitions\.').allMatches(router).length, 3);
    });

    test('every other route builds its page with _fadePage', () {
      final routes = RegExp(r'GoRoute\(').allMatches(router).length;
      final faded = RegExp(
        r'_fadePage\(\s*(?:tabRoot: true,\s*)?builder:',
      ).allMatches(router).length;
      expect(faded, routes - 2);
    });

    test('_fadePage is a 200 ms easeInOut fade', () {
      final helper = router.substring(router.indexOf('_fadePage({'));
      expect(helper, contains('GoTransitions.fade'));
      expect(helper, contains('Curves.easeInOut'));
      expect(helper, contains('Duration(milliseconds: 200)'));
    });
  });

  test('the four sections open in order, اليوم first', () {
    final router = File('lib/config/router/app_router.dart').readAsStringSync();
    final branches = router.split('StatefulShellBranch(').skip(1);
    expect(
      [
        for (final branch in branches)
          RegExp(r'path: (\w+),').firstMatch(branch)!.group(1),
      ],
      ['homePath', 'surahListPath', 'adhkarPath', 'booksPath'],
    );
    expect('tabRoot: true'.allMatches(router).length, 3);
  });

  group('mushaf routes', () {
    late String router;

    setUpAll(() {
      router = File('lib/config/router/app_router.dart').readAsStringSync();
    });

    test('the mushaf path builds the one scope that provides TafsirCubit', () {
      final route = router.substring(router.indexOf('path: mushafPath,'));
      final body = route.substring(0, route.indexOf('GoRoute('));
      expect(body, contains('_mushafScope(state)'));
      final scope = router.substring(router.indexOf('Widget _mushafScope'));
      expect(scope, contains('sl<MushafCubit>'));
      expect(scope, contains('sl<TafsirCubit>'));
    });
  });
}
