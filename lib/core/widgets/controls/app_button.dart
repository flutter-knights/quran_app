import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/app_theme.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';

enum AppButtonKind { solid, tonal, outline, text, danger, dangerSolid }

class AppButton extends StatefulWidget {
  const AppButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.kind = AppButtonKind.solid,
    this.icon,
    this.filledIcon = false,
    this.small = false,
    this.expand = false,
    this.loading = false,
    this.autofocus = false,
    this.semanticsLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonKind kind;
  final AppIconData? icon;
  final bool filledIcon;
  final bool small;
  final bool expand;
  final bool loading;
  final bool autofocus;
  final String? semanticsLabel;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  final _states = WidgetStatesController();
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _states.addListener(_sync);
  }

  void _sync() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pressed = _states.value.contains(WidgetState.pressed);
      if (pressed != _pressed) setState(() => _pressed = pressed);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final (Color? fill, Color text, Color? edge) = switch (widget.kind) {
      AppButtonKind.solid => (c.solid, c.onSolid, null),
      AppButtonKind.tonal => (c.wash, c.onWash, null),
      AppButtonKind.outline => (null, c.ink, c.lineStrong),
      AppButtonKind.text => (null, c.ink, null),
      AppButtonKind.danger => (null, c.bad, c.bad),
      AppButtonKind.dangerSolid => (c.bad, c.onBad, null),
    };
    final isText = widget.kind == AppButtonKind.text;
    final filled = fill != null;
    final style = widget.small
        ? AppType.label.copyWith(fontSize: 15)
        : AppType.label;
    final button = TextButton(
      statesController: _states,
      autofocus: widget.autofocus,
      onPressed: widget.loading ? () {} : widget.onPressed,
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(
          Size(48, widget.small || isText ? 48 : 52),
        ),
        padding: WidgetStatePropertyAll(
          EdgeInsets.symmetric(
            horizontal: isText
                ? 12
                : widget.small
                ? 16
                : 22,
            vertical: 8,
          ),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(widget.small ? 12 : 14),
          ),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) && filled ? c.wash : fill,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? c.ink3 : text,
        ),
        overlayColor: WidgetStatePropertyAll(
          filled ? Colors.transparent : c.wash,
        ),
        side: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.focused)
              ? BorderSide(color: c.focus, width: 3)
              : edge == null
              ? null
              : BorderSide(
                  color: s.contains(WidgetState.disabled) ? c.line : edge,
                  width: 1.5,
                ),
        ),
        textStyle: WidgetStatePropertyAll(
          isText ? underlined(style, c) : style,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Visibility.maintain(
            visible: !widget.loading,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                if (widget.icon case final icon?)
                  AppIcon(icon, size: 20, filled: widget.filledIcon),
                Flexible(
                  child: Text(widget.label, textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
          if (widget.loading) _LoadingLine(color: text),
        ],
      ),
    );
    return Semantics(
      container: true,
      label: widget.loading
          ? PendingS.of(context).common_loading
          : widget.semanticsLabel,
      excludeSemantics: widget.loading || widget.semanticsLabel != null,
      button: widget.loading || widget.semanticsLabel != null ? true : null,
      enabled: widget.semanticsLabel != null ? widget.onPressed != null : null,
      onTap: widget.semanticsLabel != null && !widget.loading
          ? widget.onPressed
          : null,
      child: AnimatedScale(
        scale: _pressed ? .97 : 1,
        duration: context.motion.press,
        curve: AppMotion.standard,
        child: AnimatedOpacity(
          opacity: _pressed && filled ? .86 : 1,
          duration: context.motion.press,
          child: widget.expand
              ? SizedBox(width: double.infinity, child: button)
              : button,
        ),
      ),
    );
  }
}

class _LoadingLine extends StatefulWidget {
  const _LoadingLine({required this.color});

  final Color color;

  @override
  State<_LoadingLine> createState() => _LoadingLineState();
}

class _LoadingLineState extends State<_LoadingLine>
    with SingleTickerProviderStateMixin {
  late final _run = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.motion.reduced ? _run.stop() : _run.repeat(reverse: true);
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 3,
    child: ColoredBox(
      color: widget.color.withValues(alpha: .3),
      child: AnimatedBuilder(
        animation: _run,
        builder: (context, child) => Align(
          alignment: AlignmentDirectional(_run.value * 2 - 1, 0),
          child: child,
        ),
        child: SizedBox(width: 20, child: ColoredBox(color: widget.color)),
      ),
    ),
  );
}
