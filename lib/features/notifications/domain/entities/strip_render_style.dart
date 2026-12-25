import 'package:equatable/equatable.dart';
import 'package:quran_app/features/notifications/domain/entities/strip_style.dart';

class StripRenderStyle extends Equatable {
  const StripRenderStyle({
    required this.expanded,
    required this.countdown,
    required this.look,
  });

  final bool expanded;
  final bool countdown;
  final StripLook look;

  Map<String, Object> toJson() => {
    'expanded': expanded,
    'countdown': countdown,
    'look': look.name,
  };

  @override
  List<Object?> get props => [expanded, countdown, look];
}
