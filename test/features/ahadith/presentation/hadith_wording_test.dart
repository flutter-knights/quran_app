import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_grades.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_wording.dart';

import '../../../support/app_harness.dart';
import '../hadith_fixture.dart';

void main() {
  group('the shown text', () {
    test('has no hidden marks and no space before a stop', () {
      expect(
        readable('قال " كلمة أولى "\u200F.\u200F ثم\r\nسطر ثان .'),
        'قال "كلمة أولى". ثم\nسطر ثان.',
      );
    });

    test('keeps a closing dash with the word before it', () {
      expect(readable('فلان ـ كلمة ـ آخر'), 'فلان\u00A0ـ كلمة\u00A0ـ آخر');
    });

    test('keeps every letter of the source', () {
      const source = 'قال « كلمة " ثانية » ، ثم " ثالثة " ورابعة " .';
      String letters(String text) => text.replaceAll(RegExp(r'[\s\u00A0]'), '');
      expect(letters(readable(source)), letters(source));
    });

    test('leaves quotes that do not pair as they are', () {
      expect(readable('أولى " ثانية'), 'أولى " ثانية');
    });
  });

  group('the excerpt', () {
    test('is the first quoted words, whole', () {
      expect(excerptOf('قال «أولى ثانية» ثم «ثالثة»'), '«أولى ثانية»');
      expect(excerptOf('قال " أولى ثانية " ثم " ثالثة "'), '«أولى ثانية»');
    });

    test('is the start of a text with no quoted words', () {
      expect(excerptOf(' أولى ثانية '), 'أولى ثانية');
      expect(excerptOf('أولى " ثانية'), 'أولى " ثانية');
    });

    test('is cut between words only', () {
      final words = 'أولى ثانية ثالثة رابعة'.split(' ');
      expect(cutAt(words, 2), 'أولى ثانية…');
      expect(cutAt(words, 4), 'أولى ثانية ثالثة رابعة');
    });

    test('never ends inside a salutation or before the name of Allah', () {
      final words = 'عن النبي صلى الله عليه وسلم قال'.split(' ');
      for (final count in [3, 4, 5]) {
        expect(cutAt(words, count), 'عن النبي…');
      }
      expect(cutAt(words, 6), 'عن النبي صلى الله عليه وسلم…');
      expect(cutAt('عن عَبْدِ اللَّهِ قال'.split(' '), 2), 'عن…');
      expect(
        cutAt('عن فلان رَضِيَ اللَّهُ عَنْهُ قال'.split(' '), 4),
        'عن فلان…',
      );
      expect(cutAt('قال ربنا عز وجل كلمة'.split(' '), 3), 'قال ربنا…');
    });
  });

  group('the names', () {
    late BuildContext context;

    Future<void> open(WidgetTester tester, String locale) => tester.pumpApp(
      Builder(
        builder: (c) {
          context = c;
          return const SizedBox();
        },
      ),
      locale: locale,
    );

    testWidgets('of a place, in both languages', (tester) async {
      final faith = bukhari.kutub[1];
      await open(tester, 'ar');
      expect(kitabName(context, faith), 'الإيمان');
      expect(
        placeLabel(
          context,
          bookSlug: 'sahih-bukhari',
          number: '10',
          kitab: faith,
        ),
        'صحيح البخاري، كتاب الإيمان، الحديث ١٠',
      );
      await open(tester, 'en');
      expect(
        placeLabel(
          context,
          bookSlug: 'sahih-bukhari',
          number: '10',
          kitab: faith,
        ),
        'Sahih al-Bukhari, Book of Belief, hadith 10',
      );
    });

    testWidgets('of grouped and zero numbers', (tester) async {
      await open(tester, 'ar');
      expect(hadithLabel(context, '299, 300, 301'), 'الأحاديث ٢٩٩، ٣٠٠، ٣٠١');
      expect(hadithLabel(context, '2799 , 2800'), 'الأحاديث ٢٧٩٩، ٢٨٠٠');
      expect(firstNumber(context, '299, 300, 301'), '٢٩٩');
      for (final name in [hadithLabel, hadithInline]) {
        expect(name(context, '0'), 'المقدمة');
      }
      expect(
        placeLabel(
          context,
          bookSlug: 'sahih-muslim',
          number: '0',
          kitab: bookOf('sahih-muslim').kutub.first,
        ),
        'صحيح مسلم، المقدمة',
      );
      await open(tester, 'en');
      expect(hadithLabel(context, '299, 300, 301'), 'Hadith 299, 300, 301');
    });

    testWidgets('carry the word كتاب once, and never before أبواب', (
      tester,
    ) async {
      await open(tester, 'ar');
      for (final slug in ['sahih-bukhari', 'sahih-muslim', 'al-tirmidhi']) {
        for (final kitab in bookOf(slug).kutub) {
          final label = kitabLabel(context, kitab);
          final plain = label.replaceAll(RegExp('[\u064B-\u0652]'), '');
          expect(
            RegExp('^كتاب [كک]تاب ').hasMatch(plain),
            isFalse,
            reason: label,
          );
        }
      }
      final chapters = bookOf('al-tirmidhi').kutub.firstWhere(
        (k) => k.chapter.chapterArabic.startsWith('أَبْوَابُ'),
      );
      expect(kitabLabel(context, chapters), chapters.chapter.chapterArabic);
      expect(
        kitabLabel(context, bookOf('sahih-muslim').kutub.first),
        isNot(startsWith('كتاب')),
      );
    });

    testWidgets('say Book of in English where Arabic says كتاب', (
      tester,
    ) async {
      await open(tester, 'en');
      String label(String slug, int number) => kitabLabel(
        context,
        bookOf(slug).kutub.firstWhere((kitab) => kitab.number == number),
      );
      expect(label('mishkat', 1), 'Book of Faith');
      expect(label('ibn-e-majah', 9), 'Book of Fasting');
      expect(label('sahih-muslim', 1), 'The Book of Faith');
      expect(label('al-tirmidhi', 29), 'Chapter on Medicine');
      expect(label('sahih-muslim', 0), 'Introduction');
    });

    testWidgets('of shared text have the place in Arabic digits', (
      tester,
    ) async {
      await open(tester, 'ar');
      final hadith = textOf('10', arabic: ' أولى "ثانية" ');
      expect(
        sharedHadith(
          context,
          bookSlug: 'sahih-bukhari',
          hadith: hadith,
          kitab: bukhari.kutub[1],
        ),
        'أولى "ثانية"\n\nصحيح البخاري، كتاب الإيمان، الحديث ١٠',
      );
      expect(
        sharedHadith(
          context,
          bookSlug: 'sahih-bukhari',
          hadith: hadith,
          grade: 'صحيح',
        ),
        endsWith('الحديث ١٠، صحيح'),
      );
    });

    testWidgets('of counts agree with the grade', (tester) async {
      await open(tester, 'ar');
      String count(int n) => countedHadith(context, n, HadithStatus.daeef);
      expect(count(1), 'حديث واحد ضعيف');
      expect(count(2), 'حديثان ضعيفان');
      expect(count(5), '٥ أحاديث ضعيفة');
      expect(count(75), '٧٥ حديثًا ضعيفًا');
      expect(count(100), '١٠٠ حديث ضعيف');
      expect(countedHadith(context, 75, null), '٧٥ حديثًا');
      await open(tester, 'en');
      expect(count(75), '75 weak hadith');
    });
  });
}
