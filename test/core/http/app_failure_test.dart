import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps a network error to an Indonesian message', () {
    final failure = AppFailure.fromDio(
      DioException(
        requestOptions: RequestOptions(path: '/x'),
        type: DioExceptionType.connectionError,
      ),
    );

    expect(failure.isNetwork, isTrue);
    expect(failure.message, contains('Tidak dapat terhubung'));
  });

  test('maps 401 as unauthorized', () {
    final failure = AppFailure.fromDio(
      DioException(
        requestOptions: RequestOptions(path: '/x'),
        response: Response(
          requestOptions: RequestOptions(path: '/x'),
          statusCode: 401,
          data: {'message': 'Authentication required'},
        ),
      ),
    );

    expect(failure.isUnauthorized, isTrue);
    expect(failure.statusCode, 401);
  });

  test('maps 429 to the login throttle message', () {
    final failure = AppFailure.fromDio(
      DioException(
        requestOptions: RequestOptions(path: '/x'),
        response: Response(
          requestOptions: RequestOptions(path: '/x'),
          statusCode: 429,
          data: {'message': 'Too many login attempts. Try again later.'},
        ),
      ),
    );

    expect(failure.message, contains('Terlalu banyak percobaan'));
  });

  test('reads the server error envelope and correlation id', () {
    final failure = AppFailure.fromDio(
      DioException(
        requestOptions: RequestOptions(path: '/x'),
        response: Response(
          requestOptions: RequestOptions(path: '/x'),
          statusCode: 422,
          data: {
            'code': 'VALIDATION_ERROR',
            'message': 'Checklist version must be published',
            'correlationId': 'corr-1',
          },
        ),
      ),
    );

    expect(failure.message, 'Checklist version must be published');
    expect(failure.code, 'VALIDATION_ERROR');
    expect(failure.correlationId, 'corr-1');
    expect(failure.isUnauthorized, isFalse);
  });

  test('falls back for an unknown error body', () {
    final failure = AppFailure.fromDio(
      DioException(
        requestOptions: RequestOptions(path: '/x'),
        response: Response(
          requestOptions: RequestOptions(path: '/x'),
          statusCode: 500,
          data: 'boom',
        ),
      ),
    );

    expect(failure.message, 'Terjadi kesalahan. Coba lagi.');
    expect(failure.statusCode, 500);
  });
}
