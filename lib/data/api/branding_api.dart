import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/branding.dart';

abstract interface class BrandingApi {
  Future<Branding> current();

  Future<Uint8List?> logo();
}

class HttpBrandingApi implements BrandingApi {
  HttpBrandingApi(this._dio);

  final Dio _dio;

  @override
  Future<Branding> current() async {
    final response = await _dio.get<Map<String, dynamic>>('/branding');
    return Branding.fromJson(response.data!);
  }

  @override
  Future<Uint8List?> logo() async {
    try {
      final response = await _dio.get<List<int>>(
        '/branding/logo',
        options: Options(responseType: ResponseType.bytes),
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        return null;
      }
      return Uint8List.fromList(data);
    } on DioException {
      return null;
    }
  }
}
