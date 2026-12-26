import 'package:quran_app/core/usecases/stream_usecase.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/notifications/domain/entities/alert_destination.dart';
import 'package:quran_app/features/notifications/domain/repositories/notifications_repository.dart';

class WatchOpenedAlerts extends StreamUseCase<AlertDestination, NoParams> {
  WatchOpenedAlerts({required this.repository});

  final NotificationsRepository repository;

  @override
  Stream<AlertDestination> call(NoParams params) => repository.openedAlerts();
}
