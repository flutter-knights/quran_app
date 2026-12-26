import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_text_size_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_wording.dart';

TextStyle hadithStyle(BuildContext context) => AppType.hadith
    .scaled(context.watch<HadithTextSizeCubit>().state.factor)
    .copyWith(color: context.furqan.ink);

TextScaler hadithScaler(BuildContext context) => MediaQuery.textScalerOf(
  context,
).clamp(maxScaleFactor: TextRole.hadith.maxScale);

double hadithLine(BuildContext context) {
  final style = hadithStyle(context);
  return hadithScaler(context).scale(style.fontSize!) * style.height!;
}

class HadithText extends StatelessWidget {
  const HadithText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    readable(text),
    textDirection: TextDirection.rtl,
    locale: const Locale('ar'),
    style: hadithStyle(context),
    textScaler: hadithScaler(context),
  );
}

class HadithExcerpt extends StatelessWidget {
  const HadithExcerpt(this.text, {super.key, this.lines});

  final String text;
  final int? lines;

  static const _unquoted = 4;

  @override
  Widget build(BuildContext context) {
    final quoted = quotedIn(text);
    final words = quoted ?? readable(text);
    final style = DefaultTextStyle.of(
      context,
    ).style.merge(AppType.snippet).copyWith(color: context.furqan.ink);
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: TextRole.snippet.maxScale);
    Widget show(String text) => SizedBox(
      width: double.infinity,
      child: Text(
        text,
        textDirection: TextDirection.rtl,
        locale: const Locale('ar'),
        style: style,
        textScaler: scaler,
      ),
    );
    final lines = this.lines ?? (quoted == null ? _unquoted : null);
    if (lines == null) return show(words);
    return LayoutBuilder(
      builder: (context, box) {
        bool fits(String text) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: TextDirection.rtl,
            textScaler: scaler,
            maxLines: lines,
            locale: const Locale('ar'),
          )..layout(maxWidth: box.maxWidth);
          final fits = !painter.didExceedMaxLines;
          painter.dispose();
          return fits;
        }

        if (fits(words)) return show(words);
        final parts = words.split(RegExp(r'[ \n]+'));
        var low = 1;
        var high = parts.length - 1;
        while (low < high) {
          final middle = (low + high + 1) ~/ 2;
          fits(cutAt(parts, middle)) ? low = middle : high = middle - 1;
        }
        return show(cutAt(parts, low));
      },
    );
  }
}

class HadithTextSkeleton extends StatelessWidget {
  const HadithTextSkeleton({super.key, this.lines = 5, this.height});

  final int lines;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final height = this.height ?? hadithLine(context);
    return AppSkeleton(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < lines; i++)
            SizedBox(
              height: height,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: i == lines - 1 ? .55 : 1,
                  child: Bone(
                    height: height * .36,
                    borderRadius: BorderRadius.circular(AppRadius.r1),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
