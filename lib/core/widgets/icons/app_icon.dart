import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:quran_app/core/widgets/icons/app_icons.dart';

export 'package:quran_app/core/widgets/icons/app_icons.dart';

class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size = 24,
    this.color,
    this.bold = false,
    this.filled = false,
  });

  final AppIconData icon;
  final double size;
  final Color? color;
  final bool bold;
  final bool filled;

  static final _filled = <IconPaths, IconPaths>{};

  static IconPaths _fill(IconPaths paths) => _filled[paths] ??= [
    for (final [tag, attributes as Map] in paths)
      [
        tag,
        {...attributes.cast<String, dynamic>(), 'fill': 'currentColor'},
      ],
  ];

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: HugeIcon(
      icon: filled || icon.solid ? _fill(icon.paths) : icon.paths,
      size: size,
      color: color ?? IconTheme.of(context).color,
      strokeWidth: bold ? 2 : null,
      matchTextDirection: icon.mirrors,
    ),
  );
}
