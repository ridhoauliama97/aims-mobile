import 'dart:async';

import 'package:dio/dio.dart';

import '../session/session_store.dart';

class SessionInterceptor extends Interceptor {
  SessionInterceptor({required this.store});

  static const cookieName = 'aims_session';

  final SessionStore store;
  void Function()? onUnauthorized;

  String? _token;

  String? get currentToken => _token;

  void setToken(String? token) => _token = token;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _token;
    if (token != null) {
      options.headers['cookie'] = '$cookieName=$token';
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final headers = response.headers['set-cookie'];
    if (headers != null) {
      for (final header in headers) {
        final value = _cookieValue(header);
        if (value == null) {
          continue;
        }
        if (value.isEmpty) {
          _clear();
        } else {
          setToken(value);
          unawaited(store.writeCookie(value));
        }
      }
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final isLogin = err.requestOptions.path.endsWith('/auth/login');
    if (err.response?.statusCode == 401 && !isLogin) {
      _clear();
      onUnauthorized?.call();
    }
    handler.next(err);
  }

  void _clear() {
    setToken(null);
    unawaited(store.clearCookie());
    unawaited(store.clearProfile());
  }

  String? _cookieValue(String header) {
    for (final part in header.split(';')) {
      final trimmed = part.trim();
      if (trimmed.startsWith('$cookieName=')) {
        return trimmed.substring(cookieName.length + 1);
      }
    }
    return null;
  }
}
