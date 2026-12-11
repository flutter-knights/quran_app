import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/features/home/data/datasources/remote/location_remote_data_source.dart';

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockDio dio;
  late LocationRemoteDataSource ds;

  setUp(() {
    dio = _MockDio();
    ds = LocationRemoteDataSource(dio: dio);
  });

  Response<dynamic> response(String city) => Response(
    data: {
      'address': {'country': 'x', 'city': city},
    },
    statusCode: 200,
    requestOptions: RequestOptions(path: ''),
  );

  test('requests use rounded coordinates, entity keeps precise ones', () async {
    when(
      () => dio.get(
        any(),
        options: any(named: 'options'),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer((_) async => response('Cairo'));

    final location = await ds.getCurrentLocation(
      Position(
        latitude: 30.044421,
        longitude: 31.235712,
        timestamp: DateTime(2026),
        accuracy: 10,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      ),
    );

    final queries = verify(
      () => dio.get(
        any(),
        options: any(named: 'options'),
        queryParameters: captureAny(named: 'queryParameters'),
      ),
    ).captured.cast<Map<String, dynamic>>();

    expect(queries, hasLength(2));
    for (final query in queries) {
      expect(query['lat'], 30.04);
      expect(query['lon'], 31.24);
    }
    expect(location.latitude, 30.044421);
    expect(location.longitude, 31.235712);
    expect(location.city, 'Cairo');
  });
}
