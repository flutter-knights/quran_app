import 'package:flutter/animation.dart';

class AppMotion {
  const AppMotion({this.reduced = false});

  final bool reduced;

  static const standard = Cubic(.2, 0, 0, 1);
  static const enter = Cubic(.05, .7, .1, 1);
  static const exit = Cubic(.3, 0, .8, .15);
  static const settle = Duration(milliseconds: 700);
  static const fade = Duration(milliseconds: 120);

  Duration get press => _of(120);
  Duration get change => _of(200);
  Duration get open => _of(320);
  Duration get close => _of(220);
  Duration get page => _of(280);

  Duration _of(int ms) => reduced ? Duration.zero : Duration(milliseconds: ms);
}
