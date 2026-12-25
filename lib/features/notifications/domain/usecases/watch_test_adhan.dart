import 'package:quran_app/core/usecases/stream_usecase.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/notifications/domain/entities/test_adhan_event.dart';
import 'package:quran_app/features/notifications/domain/repositories/notifications_repository.dart';

class WatchTestAdhan extends StreamUseCase<TestAdhanEvent, NoParams> {
  WatchTestAdhan({required this.repository});

  final NotificationsRepository repository;

  @override
  Stream<TestAdhanEvent> call(NoParams params) => repository.testAdhanEvents();
}
