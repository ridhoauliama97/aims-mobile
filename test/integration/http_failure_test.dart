import 'dart:io';

import 'package:aims_mobile/app/providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/core/storage/local_store.dart';
import 'package:aims_mobile/data/api/audit_api.dart';
import 'package:aims_mobile/data/api/auth_api.dart';
import 'package:aims_mobile/data/cache/audit_cache.dart';
import 'package:aims_mobile/data/repositories/audit_plan_repository.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  late Directory dir;
  late Dio dio;
  late FakeAdapter adapter;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('aims-http-failure');
    dio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'));
    adapter = FakeAdapter();
    dio.httpClientAdapter = adapter;
  });

  tearDown(() async {
    await dir.delete(recursive: true);
  });

  test('a real audit plan request maps 401 to AppFailure', () async {
    adapter.respond = ResponseBody.fromString(
      '{"message":"Authentication required"}',
      401,
      headers: {
        'content-type': ['application/json'],
      },
    );
    final repository = AuditPlanRepository(
      HttpAuditPlanApi(dio),
      AuditCache(LocalStore(dir)),
    );

    await expectLater(
      repository.fetchFirstPage(),
      throwsA(
        isA<AppFailure>()
            .having((failure) => failure.isUnauthorized, 'isUnauthorized', isTrue)
            .having((failure) => failure.message, 'message', contains('Sesi berakhir')),
      ),
    );
  });

  test('a real audit plan request maps 400 to the server message', () async {
    adapter.respond = ResponseBody.fromString(
      '{"message":"Checklist version must be published"}',
      400,
      headers: {
        'content-type': ['application/json'],
      },
    );
    final repository = AuditPlanRepository(
      HttpAuditPlanApi(dio),
      AuditCache(LocalStore(dir)),
    );

    await expectLater(
      repository.fetchFirstPage(),
      throwsA(
        isA<AppFailure>().having(
          (failure) => failure.message,
          'message',
          'Checklist version must be published',
        ),
      ),
    );
  });

  test('a real audit plan request maps a connection error', () async {
    adapter.error = DioException(
      requestOptions: RequestOptions(path: '/x'),
      type: DioExceptionType.connectionError,
    );
    final repository = AuditPlanRepository(
      HttpAuditPlanApi(dio),
      AuditCache(LocalStore(dir)),
    );

    await expectLater(
      repository.fetchFirstPage(),
      throwsA(isA<AppFailure>().having((failure) => failure.isNetwork, 'isNetwork', isTrue)),
    );
  });

  test('a wrong password is not treated as an expired session', () async {
    adapter.respond = ResponseBody.fromString(
      '{"message":"Invalid NIK or password"}',
      401,
      headers: {
        'content-type': ['application/json'],
      },
    );
    final container = ProviderContainer(
      overrides: [
        sessionStoreProvider.overrideWithValue(InMemorySessionStore()),
        authApiProvider.overrideWithValue(HttpAuthApi(dio)),
      ],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(sessionControllerProvider.notifier).login('1234', 'salah'),
      throwsA(
        isA<AppFailure>()
            .having((failure) => failure.isUnauthorized, 'isUnauthorized', isFalse)
            .having((failure) => failure.message, 'message', 'NIK atau password salah.'),
      ),
    );
  });
}
