import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../../core/widgets/design/icon_chip.dart';

class BarAction extends StatelessWidget {
  const BarAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final List<List<dynamic>> icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: IconChip(
      icon: HugeIcon(icon: icon),
      onPressed: onPressed,
    ),
  );
}
