import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';

class AppTap extends StatefulWidget {
  const AppTap({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius = BorderRadius.zero,
    this.color = Colors.transparent,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius borderRadius;
  final Color color;

  @override
  State<AppTap> createState() => _AppTapState();
}

class _AppTapState extends State<AppTap> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) => Material(
    color: widget.color,
    borderRadius: widget.borderRadius,
    child: InkWell(
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      borderRadius: widget.borderRadius,
      onFocusChange: (value) => setState(() => _focused = value),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius,
          border:
              _focused &&
                  FocusManager.instance.highlightMode ==
                      FocusHighlightMode.traditional
              ? Border.all(color: context.furqan.focus, width: 3)
              : null,
        ),
        child: widget.child,
      ),
    ),
  );
}
