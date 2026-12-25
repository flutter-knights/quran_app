import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/tab_reselect.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/docked_mini_player.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/mini_player.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _reselect = TabReselect();

  void _select(int index) {
    final current = widget.shell.currentIndex;
    if (index != current) return widget.shell.goBranch(index);
    if (!_reselect.scrollToTop()) {
      widget.shell.goBranch(index, initialLocation: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppSpace.wide;
    final ltr = Directionality.of(context) == TextDirection.ltr;
    final playing = context.select((PlaybackCubit c) => c.state.isActive);
    final sections = Sections(
      current: widget.shell.currentIndex,
      onSelect: _select,
      vertical: wide,
    );
    return TabReselectScope(
      reselect: _reselect,
      current: ModalRoute.of(context)?.isCurrent ?? true,
      child: PopScope(
        canPop: widget.shell.currentIndex == 0,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) widget.shell.goBranch(0);
        },
        child: Scaffold(
          body: wide
              ? Row(
                  children: [
                    sections,
                    Expanded(
                      child: Builder(
                        builder: (context) => MediaQuery.removePadding(
                          context: context,
                          removeLeft: ltr,
                          removeRight: !ltr,
                          child: SafeArea(
                            left: false,
                            top: false,
                            right: false,
                            child: widget.shell,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : widget.shell,
          bottomNavigationBar: wide
              ? playing
                    ? const DockedMiniPlayer()
                    : null
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [const MiniPlayer(), sections],
                ),
        ),
      ),
    );
  }
}

class Sections extends StatelessWidget {
  const Sections({
    super.key,
    required this.current,
    required this.onSelect,
    this.vertical = false,
  });

  final int current;
  final ValueChanged<int> onSelect;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final items = [
      (AppIcons.today, s.tab_today),
      (AppIcons.mushaf, s.tab_mushaf),
      (AppIcons.adhkar, s.tab_adhkar),
      (AppIcons.hadith, s.tab_hadith),
    ];
    final edge = BorderSide(color: c.line, width: 2);
    final ltr = Directionality.of(context) == TextDirection.ltr;
    List<Widget> tabs({double height = 58}) => [
      for (final (index, (icon, label)) in items.indexed)
        _Section(
          icon: icon,
          label: label,
          selected: index == current,
          vertical: vertical,
          height: height,
          onTap: () => onSelect(index),
        ),
    ];
    Widget bar(Widget child) => Semantics(
      container: true,
      explicitChildNodes: true,
      label: s.tab_sections,
      role: SemanticsRole.tabBar,
      child: child,
    );
    return Material(
      color: c.page,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: vertical ? BorderDirectional(end: edge) : Border(top: edge),
        ),
        child: SafeArea(
          left: vertical && ltr,
          right: vertical && !ltr,
          top: vertical,
          child: vertical
              ? SizedBox(
                  width: 88,
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      primary: false,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: bar(
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: tabs(
                              height: math.min(72, box.maxHeight / 4),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              : bar(
                  Row(children: [for (final t in tabs()) Expanded(child: t)]),
                ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.label,
    required this.selected,
    required this.vertical,
    required this.height,
    required this.onTap,
  });

  final AppIconData icon;
  final String label;
  final bool selected;
  final bool vertical;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final color = selected ? c.ink : c.ink2;
    return Semantics(
      role: SemanticsRole.tab,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: CustomPaint(
          foregroundPainter: selected
              ? _SectionBar(
                  c.solid,
                  vertical: vertical,
                  rtl: Directionality.of(context) == TextDirection.rtl,
                )
              : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(2, 8, 2, 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 3,
                children: [
                  AppIcon(icon, color: color, bold: selected),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: TextRole.tab.maxScale),
                    style: AppType.tab.copyWith(
                      color: color,
                      fontWeight: selected ? FontWeight.w700 : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionBar extends CustomPainter {
  const _SectionBar(this.color, {required this.vertical, required this.rtl});

  final Color color;
  final bool vertical;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    vertical
        ? Rect.fromLTWH(rtl ? -5 : size.width - 3, 16, 8, size.height - 32)
        : Rect.fromLTWH(22, -5, size.width - 44, 8),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_SectionBar old) =>
      color != old.color || vertical != old.vertical || rtl != old.rtl;
}
