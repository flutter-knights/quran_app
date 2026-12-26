import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';

class BigName extends StatelessWidget {
  const BigName(
    this.name, {
    super.key,
    this.role = TextRole.name,
    this.color,
    this.align = TextAlign.start,
  });

  final String name;
  final TextRole role;
  final Color? color;
  final TextAlign align;

  static const _stretched = {
    'البقرة': 'البقـــرة',
    'اليمين': 'اليميـــن',
    'اليسار': 'اليســـار',
    'الخلف': 'الخلـــف',
    'معايرة': 'معـــايرة',
    'الفجر': 'الفجـــر',
    'الظهر': 'الظهـــر',
    'العصر': 'العصـــر',
    'المغرب': 'المغـــرب',
    'العشاء': 'العشـــاء',
    'الجمعة': 'الجمـــعة',
    'اللغة': 'اللغـــة',
    'الموقع': 'الموقـــع',
    'الإيمان': 'الإيمـــان',
    'الجنائز': 'الجنائـــز',
    'الكهف': 'الكهـــف',
    'النحل': 'النحـــل',
    'الفتح': 'الفتـــح',
    'النجم': 'النجـــم',
    'القمر': 'القمـــر',
    'الملك': 'الملـــك',
    'القلم': 'القلـــم',
  };

  static String stretch(String name) => _stretched[name] ?? name;

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(
      context,
    ).style.merge(role.style).copyWith(color: color);
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: role.maxScale);
    final direction = Directionality.of(context);
    double widthOf(String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    return Semantics(
      header: true,
      label: name,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final long = stretch(name);
          final stretched = !context.largeText && widthOf(long) <= box.maxWidth;
          final text = stretched ? long : name;
          final fit = stretched
              ? 1.0
              : math.min(1.0, box.maxWidth / widthOf(text));
          return Text(
            text,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            textAlign: align,
            textScaler: scaler,
            style: style.copyWith(
              fontSize: style.fontSize! * fit,
              height: style.height! / fit,
            ),
          );
        },
      ),
    );
  }
}
