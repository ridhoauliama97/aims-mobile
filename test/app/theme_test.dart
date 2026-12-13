import 'dart:io';

import 'package:aims_mobile/app/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('theme uses the bundled Plus Jakarta Sans and IBM Plex Mono roles', () {
    final theme = AppTheme.light();
    expect(theme.textTheme.bodyMedium!.fontFamily, 'Plus Jakarta Sans');
    expect(theme.textTheme.titleLarge!.fontFamily, 'Plus Jakarta Sans');
    expect(theme.textTheme.labelSmall!.fontFamily, 'IBM Plex Mono');
    expect(theme.scaffoldBackgroundColor, AimsColors.paper);
    expect(theme.appBarTheme.backgroundColor, AimsColors.paper);
    expect(theme.cardTheme.shape, isA<RoundedRectangleBorder>());
  });

  test('the four Plus Jakarta Sans weights and the license are bundled', () {
    for (final name in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      expect(
        File('assets/fonts/PlusJakartaSans-$name.ttf').existsSync(),
        isTrue,
      );
    }
    expect(File('assets/fonts/OFL-PlusJakartaSans.txt').existsSync(), isTrue);
    expect(File('assets/fonts/Barlow-Regular.ttf').existsSync(), isFalse);
  });
}
