import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/notifications/domain/entities/system_settings_target.dart';
import 'package:quran_app/features/notifications/domain/repositories/notifications_repository.dart';

typedef OpenSystemSettingsParams = ({
  SystemSettingsTarget target,
  String? channel,
});

class OpenSystemSettings
    extends UseCase<Either<Failure, Unit>, OpenSystemSettingsParams> {
  OpenSystemSettings({required this.repository});

  final NotificationsRepository repository;

  @override
  Future<Either<Failure, Unit>> call(OpenSystemSettingsParams params) =>
      repository.openSystemSettings(params.target, channel: params.channel);
}
