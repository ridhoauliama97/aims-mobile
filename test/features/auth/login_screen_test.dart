import 'dart:async';

import 'package:aims_mobile/app/providers.dart';
import 'package:aims_mobile/core/http/app_failure.dart';
import 'package:aims_mobile/features/auth/login_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

class _GatedAuthApi extends FakeAuthApi {
  _GatedAuthApi(this.gate);

  final Completer<void> gate;

  @override
  Future<void> login(String username, String password) async {
    await gate.future;
    await super.login(username, password);
  }
}

Future<ProviderContainer> pumpLogin(
  WidgetTester tester, {
  required FakeAuthApi auth,
  InMemorySessionStore? store,
}) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionStoreProvider.overrideWithValue(store ?? InMemorySessionStore()),
        authApiProvider.overrideWithValue(auth),
        brandingProvider.overrideWith((ref) async => brandingFixture),
        brandingLogoProvider.overrideWith((ref) async => null),
      ],
      child: const MaterialApp(home: LoginScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(LoginScreen)));
}

void main() {
  testWidgets('validates empty fields', (tester) async {
    await pumpLogin(tester, auth: FakeAuthApi()..profile = profileFixture);

    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('NIK wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
  });

  testWidgets('shows loading, success dialog, splash, then authenticates', (
    tester,
  ) async {
    final gate = Completer<void>();
    final store = InMemorySessionStore();
    final auth = _GatedAuthApi(gate)..profile = profileFixture;
    final container = await pumpLogin(tester, auth: auth, store: store);

    await tester.enterText(find.byKey(const Key('login-nik')), '1234');
    await tester.enterText(find.byKey(const Key('login-password')), 'secret');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pump();

    expect(find.byKey(const Key('login-loading')), findsOneWidget);
    expect(find.text('Memproses login...'), findsOneWidget);
    expect(find.byKey(const Key('login-submit')), findsNothing);

    gate.complete();
    for (var attempt = 0; attempt < 10; attempt++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byKey(const Key('login-success-dialog')).evaluate().isNotEmpty) {
        break;
      }
    }

    expect(find.byKey(const Key('login-success-dialog')), findsOneWidget);
    expect(find.text('Login berhasil'), findsOneWidget);
    expect(
      find.textContaining('Selamat datang kembali, Auditor Satu'),
      findsOneWidget,
    );
    expect(
      container.read(sessionControllerProvider),
      isNot(isA<SessionAuthenticated>()),
    );

    await tester.tap(find.byKey(const Key('login-success-continue')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byKey(const Key('login-splash')), findsOneWidget);
    expect(
      container.read(sessionControllerProvider),
      isNot(isA<SessionAuthenticated>()),
    );

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(
      container.read(sessionControllerProvider),
      isA<SessionAuthenticated>(),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('login.last_nik'), '1234');
    expect(await store.readProfile(), isNotNull);
  });

  testWidgets('failed login returns to the form with the error', (
    tester,
  ) async {
    final gate = Completer<void>();
    final auth = _GatedAuthApi(gate)
      ..profile = profileFixture
      ..loginError = const AppFailure(message: 'NIK atau password salah.');
    final container = await pumpLogin(tester, auth: auth);

    await tester.enterText(find.byKey(const Key('login-nik')), '1234');
    await tester.enterText(find.byKey(const Key('login-password')), 'wrong');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pump();

    expect(find.byKey(const Key('login-loading')), findsOneWidget);
    gate.complete();
    for (var attempt = 0; attempt < 5; attempt++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.byKey(const Key('login-submit')), findsOneWidget);
    expect(find.byKey(const Key('login-error')), findsOneWidget);
    expect(find.text('NIK atau password salah.'), findsOneWidget);
    expect(find.byKey(const Key('login-success-dialog')), findsNothing);
    expect(find.byKey(const Key('login-splash')), findsNothing);
    expect(
      container.read(sessionControllerProvider),
      isNot(isA<SessionAuthenticated>()),
    );
  });

  testWidgets('prefills the last NIK', (tester) async {
    SharedPreferences.setMockInitialValues({'login.last_nik': '1234'});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStoreProvider.overrideWithValue(InMemorySessionStore()),
          authApiProvider.overrideWithValue(
            FakeAuthApi()..profile = profileFixture,
          ),
          brandingProvider.overrideWith((ref) async => brandingFixture),
          brandingLogoProvider.overrideWith((ref) async => null),
        ],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final field = tester.widget<TextFormField>(
      find.byKey(const Key('login-nik')),
    );
    expect(field.controller!.text, '1234');
  });
}
