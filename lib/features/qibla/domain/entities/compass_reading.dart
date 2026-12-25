import 'package:equatable/equatable.dart';

class CompassReading extends Equatable {
  const CompassReading({this.heading, this.accuracy});

  final double? heading;
  final double? accuracy;

  @override
  List<Object?> get props => [heading, accuracy];
}
