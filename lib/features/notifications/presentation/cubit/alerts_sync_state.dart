import 'package:equatable/equatable.dart';

class AlertsSyncState extends Equatable {
  const AlertsSyncState({this.syncedAt, this.failed = false});

  final DateTime? syncedAt;
  final bool failed;

  @override
  List<Object?> get props => [syncedAt, failed];
}
