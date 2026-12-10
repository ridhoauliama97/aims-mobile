import 'dart:convert';

import 'package:dio/dio.dart';

class AppFailure implements Exception {
  const AppFailure({
    required this.message,
    this.code,
    this.correlationId,
    this.statusCode,
    this.isNetwork = false,
    this.isUnauthorized = false,
  });

  factory AppFailure.fromDio(DioException error) {
    final status = error.response?.statusCode;
    final body = _asMap(error.response?.data);
    final code = body?['code'] as String?;
    final correlationId = body?['correlationId'] as String?;

    if (status == 401) {
      return AppFailure(
        message: 'Sesi berakhir. Silakan masuk lagi.',
        code: code,
        correlationId: correlationId,
        statusCode: status,
        isUnauthorized: true,
      );
    }
    if (status == 429) {
      return AppFailure(
        message: 'Terlalu banyak percobaan. Coba lagi beberapa menit.',
        code: code,
        correlationId: correlationId,
        statusCode: status,
      );
    }
    if (status == null ||
        error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return const AppFailure(
        message: 'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
        isNetwork: true,
      );
    }

    final serverMessage = body?['message'] as String?;
    return AppFailure(
      message: serverMessage ?? 'Terjadi kesalahan. Coba lagi.',
      code: code,
      correlationId: correlationId,
      statusCode: status,
    );
  }

  final String message;
  final String? code;
  final String? correlationId;
  final int? statusCode;
  final bool isNetwork;
  final bool isUnauthorized;

  static Map<String, dynamic>? _asMap(Object? data) {
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    if (data is String) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
      } on FormatException {
        return null;
      }
    }
    return null;
  }

  @override
  String toString() => message;
}
