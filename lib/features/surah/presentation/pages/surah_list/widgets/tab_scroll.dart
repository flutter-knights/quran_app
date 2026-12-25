import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/widgets/layout/tab_reselect.dart';

mixin TabScroll<T extends StatefulWidget> on State<T> {
  final scroll = ScrollController();
  TabReselect? _reselect;

  bool get active;

  void onTop() {}

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reselect?.remove(_toTop);
    _reselect = TabReselectScope.maybeOf(context)?..add(_toTop);
  }

  @override
  void dispose() {
    _reselect?.remove(_toTop);
    scroll.dispose();
    super.dispose();
  }

  bool _toTop() {
    if (!active ||
        !scroll.hasClients ||
        !TabReselectScope.isPageVisible(context)) {
      return false;
    }
    final position = scroll.position;
    if (position.pixels <= position.minScrollExtent) return false;
    onTop();
    if (context.motion.reduced) {
      position.jumpTo(position.minScrollExtent);
      return true;
    }
    position
        .animateTo(
          position.minScrollExtent,
          duration: context.motion.open,
          curve: AppMotion.enter,
        )
        .whenComplete(() {
          if (mounted && scroll.hasClients) {
            scroll.jumpTo(scroll.position.minScrollExtent);
          }
        });
    return true;
  }
}
