import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';

const _handle = 12.0;
const _nameRise = 10.0;

class PlayerLayout extends StatefulWidget {
  const PlayerLayout({
    super.key,
    required this.top,
    required this.name,
    required this.place,
    required this.transport,
    required this.panel,
    required this.footer,
  });

  final Widget Function(bool wide) top;
  final Widget Function(bool wide) name;
  final Widget? place;
  final Widget? transport;
  final Widget panel;
  final Widget? footer;

  @override
  State<PlayerLayout> createState() => _PlayerLayoutState();
}

class _PlayerLayoutState extends State<PlayerLayout> {
  bool _scrolled = false;

  bool _onMetrics(ScrollMetrics metrics) {
    final scrolled = metrics.pixels > 0;
    if (metrics.axis == Axis.vertical && scrolled != _scrolled) {
      setState(() => _scrolled = scrolled);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= AppSpace.wide && size.height < AppSpace.wide;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          top: 8,
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: double.infinity,
          child: Stack(
            children: [
              Positioned.fill(
                top: _handle + AppSpace.target - (wide ? 0 : _nameRise),
                child: wide
                    ? _columns(context)
                    : Column(
                        children: [
                          Expanded(child: _watched(_column(context))),
                          ?widget.footer,
                        ],
                      ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Handle(),
                  ColoredBox(
                    color: _scrolled && !wide
                        ? context.furqan.raised
                        : Colors.transparent,
                    child: widget.top(wide),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _watched(Widget child) => NotificationListener<ScrollNotification>(
    onNotification: (n) => _onMetrics(n.metrics),
    child: NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _onMetrics(n.metrics),
      child: child,
    ),
  );

  Widget _panel(BuildContext context) => AnimatedSwitcher(
    duration: context.motion.change,
    layoutBuilder: (current, previous) => Stack(
      alignment: Alignment.topCenter,
      children: [...previous, ?current],
    ),
    child: widget.panel,
  );

  Widget _column(BuildContext context) => CustomScrollView(
    slivers: [
      SliverToBoxAdapter(child: widget.name(false)),
      if (widget.place case final place?) SliverToBoxAdapter(child: place),
      if (widget.transport case final transport?)
        PinnedHeaderSliver(child: _Pinned(transport)),
      const SliverToBoxAdapter(child: RowDivider()),
      SliverToBoxAdapter(child: _panel(context)),
    ],
  );

  Widget _columns(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: widget.name(true)),
                  if (widget.place case final place?)
                    SliverToBoxAdapter(child: place),
                ],
              ),
            ),
            ?widget.transport,
          ],
        ),
      ),
      VerticalDivider(width: 1, color: context.furqan.line),
      Expanded(
        child: Column(
          children: [
            Expanded(child: SingleChildScrollView(child: _panel(context))),
            ?widget.footer,
          ],
        ),
      ),
    ],
  );
}

class _Pinned extends StatelessWidget {
  const _Pinned(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.furqan.raised,
    child: Padding(padding: const EdgeInsets.only(top: 4), child: child),
  );
}

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 36,
      height: 4,
      margin: const EdgeInsets.fromLTRB(0, 2, 0, 6),
      decoration: BoxDecoration(
        color: context.furqan.lineStrong,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}
