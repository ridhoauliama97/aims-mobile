import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/user_profile.dart';

abstract interface class AuthApi {
  Future<void> login(String username, String password);

  Future<UserProfile> me();

  Future<void> logout();

  Future<Uint8List> avatar();
}

class HttpAuthApi implements AuthApi {
  HttpAuthApi(this._dio);

  final Dio _dio;

  @override
  Future<void> login(String username, String password) async {
    await _dio.post<void>('/auth/login', data: {'username': username, 'password': password});
  }

  @override
  Future<UserProfile> me() async {
    final response = await _dio.get<Map<String, dynamic>>('/auth/me');
    return UserProfile.fromJson(response.data!);
  }

  @override
  Future<void> logout() async {
    await _dio.post<void>('/auth/logout');
  }

  @override
  Future<Uint8List> avatar() async {
    final response = await _dio.get<List<int>>(
      '/auth/me/avatar',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? const []);
  }
}
