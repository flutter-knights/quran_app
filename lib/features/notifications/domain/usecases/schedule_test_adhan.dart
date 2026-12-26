import 'package:dartz/dartz.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/domain/repositories/notifications_repository.dart';

class ScheduleTestAdhanParams {
  const ScheduleTestAdhanParams({
    required this.prayer,
    required this.alert,
    required this.localeCode,
  });

  final PrayerName prayer;
  final PrayerAlert alert;
  final String localeCode;
}

class ScheduleTestAdhan
    extends UseCase<Either<Failure, Unit>, ScheduleTestAdhanParams> {
  ScheduleTestAdhan({required this.repository});

  final NotificationsRepository repository;

  @override
  Future<Either<Failure, Unit>> call(ScheduleTestAdhanParams params) =>
      repository.scheduleTestAdhan(
        prayer: params.prayer,
        alert: params.alert,
        localeCode: params.localeCode,
      );
}
