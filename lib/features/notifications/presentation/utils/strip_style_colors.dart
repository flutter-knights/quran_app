import 'package:quran_app/features/notifications/domain/entities/strip_render_style.dart';
import 'package:quran_app/features/notifications/domain/entities/strip_style.dart';

StripRenderStyle stripRenderStyle(StripStyle style) => StripRenderStyle(
  expanded: style.expanded,
  countdown: style.showCountdown,
  look: style.look,
);
