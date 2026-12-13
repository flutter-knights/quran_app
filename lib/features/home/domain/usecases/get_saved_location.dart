import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/repositories/location_repository.dart';

class GetSavedLocation {
  final LocationRepository locationRepository;

  GetSavedLocation({required this.locationRepository});

  Location? call() => locationRepository.getSaved();
}
