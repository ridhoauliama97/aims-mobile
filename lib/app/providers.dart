import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/http/api_client.dart';
import '../core/http/session_interceptor.dart';
import '../core/session/secure_session_store.dart';
import '../core/session/session_store.dart';
import '../data/api/auth_api.dart';
import '../data/api/branding_api.dart';
import '../data/models/branding.dart';

final appSupportDirProvider = Provider<Directory>(
  (ref) => throw UnimplementedError('appSupportDirProvider must be overridden in bootstrap'),
);

final sessionStoreProvider = Provider<SessionStore>((ref) => SecureSessionStore());

final sessionInterceptorProvider = Provider<SessionInterceptor>(
  (ref) => SessionInterceptor(store: ref.watch(sessionStoreProvider)),
);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(sessionInterceptor: ref.watch(sessionInterceptorProvider)),
);

final authApiProvider = Provider<AuthApi>(
  (ref) => HttpAuthApi(ref.watch(apiClientProvider).dio),
);

final brandingApiProvider = Provider<BrandingApi>(
  (ref) => HttpBrandingApi(ref.watch(apiClientProvider).dio),
);

final brandingProvider = FutureProvider<Branding>(
  (ref) => ref.watch(brandingApiProvider).current(),
);

final brandingLogoProvider = FutureProvider<Uint8List?>(
  (ref) => ref.watch(brandingApiProvider).logo(),
);
