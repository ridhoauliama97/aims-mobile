import 'package:aims_mobile/app/providers.dart';
import 'package:aims_mobile/features/auth/login_screen.dart';
import 'package:aims_mobile/features/session/session_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  testWidgets('validates empty fields, logs in, and remembers the NIK', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = InMemorySessionStore();
    final auth = FakeAuthApi()..profile = profileFixture;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStoreProvider.overrideWithValue(store),
          authApiProvider.overrideWithValue(auth),
          brandingProvider.overrideWith((ref) async => brandingFixture),
          brandingLogoProvider.overrideWith((ref) async => null),
        ],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('NIK wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('login-nik')), '1234');
    await tester.enterText(find.byKey(const Key('login-password')), 'secret');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(tester.element(find.byType(LoginScreen)));
    expect(container.read(sessionControllerProvider), isA<SessionAuthenticated>());
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('login.last_nik'), '1234');
  });

  testWidgets('prefills the last NIK', (tester) async {
    SharedPreferences.setMockInitialValues({'login.last_nik': '1234'});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStoreProvider.overrideWithValue(InMemorySessionStore()),
          authApiProvider.overrideWithValue(FakeAuthApi()..profile = profileFixture),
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
