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
    required super.child,
  });

  final TabReselect reselect;

  static TabReselect? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<TabReselectScope>()?.reselect;

  @override
  bool updateShouldNotify(TabReselectScope old) => reselect != old.reselect;
}
