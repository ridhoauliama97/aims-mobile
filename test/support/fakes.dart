import 'dart:typed_data';

import 'package:aims_mobile/core/session/session_store.dart';
import 'package:aims_mobile/data/api/auth_api.dart';
import 'package:aims_mobile/data/models/user_profile.dart';
import 'package:dio/dio.dart';

class InMemorySessionStore implements SessionStore {
  InMemorySessionStore({String? initialCookie, Map<String, dynamic>? initialProfile})
    : _cookie = initialCookie,
      _profile = initialProfile;

  String? _cookie;
  Map<String, dynamic>? _profile;

  @override
  Future<String?> readCookie() async => _cookie;

  @override
  Future<void> writeCookie(String value) async {
    _cookie = value;
  }

  @override
  Future<void> clearCookie() async {
    _cookie = null;
  }

  @override
  Future<Map<String, dynamic>?> readProfile() async => _profile;

  @override
  Future<void> writeProfile(Map<String, dynamic> json) async {
    _profile = json;
  }

  @override
  Future<void> clearProfile() async {
    _profile = null;
  }
}

class FakeAdapter implements HttpClientAdapter {
  RequestOptions? lastRequest;
  ResponseBody respond = ResponseBody.fromString('{}', 200);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return respond;
  }

  @override
  void close({bool force = false}) {}
}

class FakeAuthApi implements AuthApi {
  UserProfile? profile;
  Object? loginError;
  Object? meError;
  int loginCalls = 0;

  @override
  Future<void> login(String username, String password) async {
    loginCalls += 1;
    if (loginError != null) {
      throw loginError!;
    }
  }

  @override
  Future<UserProfile> me() async {
    if (meError != null) {
      throw meError!;
    }
    return profile!;
  }

  @override
  Future<void> logout() async {}

  @override
  Future<Uint8List> avatar() async => Uint8List(0);
}
