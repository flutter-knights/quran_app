import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/layout/tab_reselect.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';

class AppPage extends StatefulWidget {
  const AppPage({
    super.key,
    this.title,
    this.subtitle,
    this.titleWidget,
    this.actions = const [],
    this.root = false,
    this.big = false,
    this.onBack,
    this.bottom,
    required this.child,
  });

  final String? title;
  final String? subtitle;
  final Widget? titleWidget;
  final List<Widget> actions;
  final bool root;
  final bool big;
  final VoidCallback? onBack;
  final Widget? bottom;
  final Widget child;

  @override
  State<AppPage> createState() => _AppPageState();
}

class _AppPageState extends State<AppPage> {
  TabReselect? _reselect;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reselect?.remove(_scrollToTop);
    _reselect = TabReselectScope.maybeOf(context)?..add(_scrollToTop);
  }

  @override
  void dispose() {
    _reselect?.remove(_scrollToTop);
    super.dispose();
  }

  bool _scrollToTop() {
    if (!TickerMode.valuesOf(context).enabled ||
        ModalRoute.of(context)?.isCurrent != true) {
      return false;
    }
    final controller = PrimaryScrollController.maybeOf(context);
    if (controller == null || !controller.hasClients) return false;
    final scrolled = controller.positions.where((p) => p.pixels > 0).toList();
    if (scrolled.isEmpty) return false;
    final motion = context.motion;
    for (final position in scrolled) {
      motion.reduced
          ? position.jumpTo(0)
          : position.animateTo(
              0,
              duration: motion.open,
              curve: AppMotion.enter,
            );
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: widget.bottom,
    body: SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TopBar(
            title: widget.title,
            subtitle: widget.subtitle,
            titleWidget: widget.titleWidget,
            actions: widget.actions,
            root: widget.root,
            big: widget.big,
            onBack: widget.onBack,
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSpace.contentWidth,
                ),
                child: widget.child,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    this.title,
    this.subtitle,
    this.titleWidget,
    this.actions = const [],
    this.root = false,
    this.big = false,
    this.onBack,
  });

  final String? title;
  final String? subtitle;
  final Widget? titleWidget;
  final List<Widget> actions;
  final bool root;
  final bool big;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: big ? 64 : 56),
    child: Padding(
      padding: EdgeInsetsDirectional.only(start: root ? 12 : 8, end: 8),
      child: Row(
        spacing: 4,
        children: [
          if (!root)
            AppIconButton(
              AppIcons.back,
              label: PendingS.of(context).common_back,
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child:
                  titleWidget ??
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (title case final title?)
                        big
                            ? Semantics(
                                header: true,
                                child: Text(
                                  title,
                                  textScaler: MediaQuery.textScalerOf(
                                    context,
                                  ).clamp(maxScaleFactor: 1.4),
                                  style: AppType.title.copyWith(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    color: context.furqan.ink,
                                  ),
                                ),
                              )
                            : AppText(
                                title,
                                role: TextRole.screenTitle,
                                heading: true,
                                maxLines: context.largeText ? 2 : null,
                              ),
                      if (subtitle case final subtitle?)
                        AppText(
                          subtitle,
                          role: TextRole.caption,
                          color: context.furqan.ink2,
                          maxLines: context.largeText ? 2 : null,
                        ),
                    ],
                  ),
            ),
          ),
          ...actions,
        ],
      ),
    ),
  );
}
