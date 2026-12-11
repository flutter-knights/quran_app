import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/utils/dio_error_handler.dart';

DioException badRequest(dynamic data) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: 400, data: data),
  );
}

void main() {
  setUp(() => Intl.defaultLocale = 'en');
  tearDown(() => Intl.defaultLocale = null);

  group('DioErrorHandler 400', () {
    test('ignores the server message of a map body', () {
      final failure = DioErrorHandler.handle(badRequest({'message': 'bad'}));
      expect(failure, isA<BadRequestFailure>());
      expect(failure.message, 'Bad request.');
    });

    test('localizes to Arabic', () {
      Intl.defaultLocale = 'ar';
      final failure = DioErrorHandler.handle(badRequest(null));
      expect(failure.message, 'الطلب غير صالح.');
    });

    for (final entry in {
      'null': null,
      'string': '<html>oops</html>',
      'map without message': {'error': 1},
    }.entries) {
      test('falls back for a ${entry.key} body', () {
        final failure = DioErrorHandler.handle(badRequest(entry.value));
        expect(failure, isA<BadRequestFailure>());
        expect(failure.message, 'Bad request.');
      });
    }
  });
}
