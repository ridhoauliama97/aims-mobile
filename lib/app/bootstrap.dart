import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../core/config/api_config.dart';
import 'app.dart';
import 'providers.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final baseUrl = ApiConfig.baseUrl;
  assert(baseUrl.isNotEmpty);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final directory = await getApplicationSupportDirectory();
  runApp(
    ProviderScope(
      overrides: [appSupportDirProvider.overrideWithValue(directory)],
      child: const AimsApp(),
    ),
  );
}
