import 'package:quran_app/core/errors/failure.dart';

class StorageFullFailure extends Failure {
  const StorageFullFailure(super.message);
}

class HadithIndexFailure extends Failure {
  const HadithIndexFailure(super.message);
}
