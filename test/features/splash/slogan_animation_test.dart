import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/splash/pages/widgets/slogan_animation.dart';

void main() {
  testWidgets('the slogan reads right to left under an LTR app', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: SloganAnimation(slogan: 'أول ثاني ثالث', onLoaded: _noop),
      ),
    );
    await tester.pump(const Duration(seconds: 10));
    expect(
      tester.getTopLeft(find.text('أول')).dx,
      greaterThan(tester.getTopLeft(find.text('ثالث')).dx),
    );
  });
}

void _noop() {}
