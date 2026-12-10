import 'package:aims_mobile/core/http/session_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  test('stores the session cookie from a login response', () async {
    final store = InMemorySessionStore();
    final dio = Dio(BaseOptions(baseUrl: 'http://test'));
    final adapter = FakeAdapter()
      ..respond = ResponseBody.fromString(
        '',
        204,
        headers: {
          'set-cookie': ['aims_session=abc123; Path=/; HttpOnly; Max-Age=28800'],
        },
      );
    dio.httpClientAdapter = adapter;
    final interceptor = SessionInterceptor(store: store);
    dio.interceptors.add(interceptor);

    await dio.post('/api/v1/auth/login');
    await pumpEventQueue();

    expect(await store.readCookie(), 'abc123');
    expect(interceptor.currentToken, 'abc123');
  });

  test('adds the cookie header to later requests', () async {
    final store = InMemorySessionStore(initialCookie: 'abc123');
    final interceptor = SessionInterceptor(store: store);
    interceptor.setToken('abc123');
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))
      ..httpClientAdapter = FakeAdapter();
    dio.interceptors.add(interceptor);

    await dio.get('/api/v1/auth/me');
    final adapter = dio.httpClientAdapter as FakeAdapter;

    expect(adapter.lastRequest!.headers['cookie'], 'aims_session=abc123');
  });

  test('clears the cookie and notifies on 401', () async {
    var unauthorized = false;
    final store = InMemorySessionStore(initialCookie: 'abc123');
    final interceptor = SessionInterceptor(store: store)..setToken('abc123');
    interceptor.onUnauthorized = () => unauthorized = true;
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))
      ..httpClientAdapter = (FakeAdapter()..respond = ResponseBody.fromString('{}', 401));
    dio.interceptors.add(interceptor);

    await expectLater(dio.get('/api/v1/auth/me'), throwsA(isA<DioException>()));
    await pumpEventQueue();

    expect(unauthorized, isTrue);
    expect(interceptor.currentToken, isNull);
    expect(await store.readCookie(), isNull);
  });

  test('does not treat a wrong login password as an expired session', () async {
    var unauthorized = false;
    final store = InMemorySessionStore(initialCookie: 'abc123');
    final interceptor = SessionInterceptor(store: store)..setToken('abc123');
    interceptor.onUnauthorized = () => unauthorized = true;
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))
      ..httpClientAdapter = (FakeAdapter()
        ..respond = ResponseBody.fromString(
          '{"message":"Invalid NIK or password"}',
          401,
          headers: {
            'content-type': ['application/json'],
          },
        ));
    dio.interceptors.add(interceptor);

    await expectLater(
      dio.post('/api/v1/auth/login'),
      throwsA(isA<DioException>()),
    );
    await pumpEventQueue();

    expect(unauthorized, isFalse);
    expect(interceptor.currentToken, 'abc123');
    expect(await store.readCookie(), 'abc123');
  });

  test('clears the token when the server expires the cookie', () async {
    final store = InMemorySessionStore(initialCookie: 'abc123');
    final interceptor = SessionInterceptor(store: store)..setToken('abc123');
    final dio = Dio(BaseOptions(baseUrl: 'http://test'))
      ..httpClientAdapter = (FakeAdapter()
        ..respond = ResponseBody.fromString(
          '',
          204,
          headers: {
            'set-cookie': ['aims_session=; Path=/; Max-Age=0'],
          },
        ));
    dio.interceptors.add(interceptor);

    await dio.post('/api/v1/auth/logout');
    await pumpEventQueue();

    expect(interceptor.currentToken, isNull);
    expect(await store.readCookie(), isNull);
  });
}
