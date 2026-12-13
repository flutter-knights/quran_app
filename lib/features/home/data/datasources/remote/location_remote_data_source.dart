import 'dart:async';

import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:quran_app/core/errors/exceptions.dart';
import 'package:quran_app/core/helper%20functions/coordinate_helpers.dart';
import 'package:quran_app/features/home/data/models/location_model.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';

class LocationRemoteDataSource {
  final Dio dio;
  final geo.GeolocatorPlatform geolocator;

  LocationRemoteDataSource({
    required this.dio,
    geo.GeolocatorPlatform? geolocator,
  }) : geolocator = geolocator ?? geo.GeolocatorPlatform.instance;

  Future<void> checkAccess() async {
    if (!await geolocator.isLocationServiceEnabled()) {
      throw LocationServiceDisabledException();
    }
    _throwIfNotGranted(await geolocator.checkPermission());
  }

  Future<void> requestAccess() async {
    var permission = await geolocator.checkPermission();
    if (permission == geo.LocationPermission.denied) {
      try {
        permission = await geolocator.requestPermission();
      } on geo.PermissionRequestInProgressException {
        throw LocationTimeoutException();
      }
    }
    final serviceEnabled = await geolocator.isLocationServiceEnabled();
    _throwIfNotGranted(permission);
    if (!serviceEnabled) throw LocationServiceDisabledException();
  }

  Future<geo.Position> getPosition() => _mapFixErrors(() async {
    try {
      return await geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(
          timeLimit: Duration(seconds: 15),
        ),
      );
    } on TimeoutException {
      final lastKnown = await geolocator.getLastKnownPosition();
      if (lastKnown != null) return lastKnown;
      throw LocationTimeoutException();
    }
  });

  Future<T> _mapFixErrors<T>(Future<T> Function() fix) async {
    try {
      return await fix();
    } on geo.LocationServiceDisabledException {
      throw LocationServiceDisabledException();
    } on geo.PermissionDeniedException {
      throw LocationPermissionDeniedException();
    }
  }

  Future<geo.Position> determinePosition() async {
    if (!await geolocator.isLocationServiceEnabled()) {
      throw LocationServiceDisabledException();
    }

    var permission = await geolocator.checkPermission();
    if (permission == geo.LocationPermission.denied) {
      permission = await geolocator.requestPermission();
    }
    _throwIfNotGranted(permission);
    return getPosition();
  }

  Future<bool> openAppSettings() => geolocator.openAppSettings();

  Future<bool> openLocationSettings() => geolocator.openLocationSettings();

  Future<Location> reverseGeocode(double latitude, double longitude) async {
    final lat = roundCoordinate(latitude);
    final lon = roundCoordinate(longitude);
    final arResponse = await _reverse(lat, lon, 'ar');
    final enResponse = await _reverse(lat, lon, 'en');
    return LocationModel.fromJson(
      latitude: latitude,
      longitude: longitude,
      arJson: arResponse.data,
      enJson: enResponse.data,
    );
  }

  Future<Response<dynamic>> _reverse(double lat, double lon, String language) {
    return dio.get(
      'https://nominatim.openstreetmap.org/reverse',
      options: Options(
        headers: {'User-Agent': 'quran-app/1.0'},
        receiveTimeout: const Duration(seconds: 8),
      ),
      queryParameters: {
        'lat': lat,
        'lon': lon,
        'format': 'json',
        'accept-language': language,
      },
    );
  }

  void _throwIfNotGranted(geo.LocationPermission permission) {
    if (permission == geo.LocationPermission.deniedForever) {
      throw LocationPermissionDeniedForeverException();
    }
    if (permission == geo.LocationPermission.denied) {
      throw LocationPermissionDeniedException();
    }
  }
}
