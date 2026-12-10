import 'package:dio/dio.dart';

import '../config/api_config.dart';
import 'session_interceptor.dart';

class ApiClient {
  ApiClient({required this.sessionInterceptor, String? baseUrl})
    : dio = Dio(
        BaseOptions(
          baseUrl: '${baseUrl ?? ApiConfig.baseUrl}/api/v1',
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
          sendTimeout: const Duration(seconds: 60),
        ),
      ) {
    dio.interceptors.add(sessionInterceptor);
  }

  final Dio dio;
  final SessionInterceptor sessionInterceptor;

  void setSessionToken(String? token) => sessionInterceptor.setToken(token);
}
