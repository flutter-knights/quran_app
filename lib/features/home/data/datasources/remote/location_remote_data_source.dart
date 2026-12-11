import 'dart:async';

import 'package:geolocator/geolocator.dart'
    hide LocationServiceDisabledException;
import 'package:quran_app/core/errors/exceptions.dart';
import 'package:quran_app/core/helper%20functions/coordinate_helpers.dart';
import 'package:quran_app/features/home/data/models/location_model.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:dio/dio.dart';

class LocationRemoteDataSource {
  final Dio dio;
  LocationRemoteDataSource({required this.dio});

  Future<Position> determinePosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationServiceDisabledException();
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw LocationPermissionDeniedException();
    }
    if (permission == LocationPermission.deniedForever) {
      throw LocationPermissionDeniedForeverException();
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 15),
        ),
      );
    } on TimeoutException {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) return lastKnown;
      throw LocationTimeoutException();
    }
  }

  Future<Location> getCurrentLocation(Position position) async {
    final lat = roundCoordinate(position.latitude);
    final lon = roundCoordinate(position.longitude);
    final arResponse = await dio.get(
      'https://nominatim.openstreetmap.org/reverse',
      options: Options(headers: {'User-Agent': 'quran-app/1.0'}),
      queryParameters: {
        'lat': lat,
        'lon': lon,
        'format': 'json',
        'accept-language': 'ar',
      },
    );

    final enResponse = await dio.get(
      'https://nominatim.openstreetmap.org/reverse',
      options: Options(headers: {'User-Agent': 'quran-app/1.0'}),
      queryParameters: {
        'lat': lat,
        'lon': lon,
        'format': 'json',
        'accept-language': 'en',
      },
    );
    return LocationModel.fromJson(
      latitude: position.latitude,
      longitude: position.longitude,
      arJson: arResponse.data,
      enJson: enResponse.data,
    );
  }
}
