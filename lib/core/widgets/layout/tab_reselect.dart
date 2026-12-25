import 'package:flutter/widgets.dart';

class TabReselect {
  final _pages = <bool Function()>{};

  void add(bool Function() page) => _pages.add(page);
  void remove(bool Function() page) => _pages.remove(page);

  bool scrollToTop() => _pages.any((page) => page());
}

class TabReselectScope extends InheritedWidget {
  const TabReselectScope({
    super.key,
    required this.reselect,
    this.current = true,
    required super.child,
  });

  final TabReselect reselect;
  final bool current;

  static TabReselect? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<TabReselectScope>()?.reselect;

  static bool isPageVisible(BuildContext context) {
    final shell = context
        .dependOnInheritedWidgetOfExactType<TabReselectScope>();
    return (shell?.current ?? true) &&
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.of(context)?.isCurrent ?? true);
  }

  @override
  bool updateShouldNotify(TabReselectScope old) =>
      reselect != old.reselect || current != old.current;
}
