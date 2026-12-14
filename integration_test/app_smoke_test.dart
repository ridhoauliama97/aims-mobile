import 'package:aims_mobile/app/bootstrap.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app boots to the login or hub screen', (tester) async {
    await bootstrap();
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      if (find.text('Masuk').evaluate().isNotEmpty ||
          find.textContaining('Welcome back!,').evaluate().isNotEmpty) {
        break;
      }
    }

    expect(
      find.text('Masuk').evaluate().isNotEmpty ||
          find.textContaining('Welcome back!,').evaluate().isNotEmpty,
      isTrue,
    );
  });
}
