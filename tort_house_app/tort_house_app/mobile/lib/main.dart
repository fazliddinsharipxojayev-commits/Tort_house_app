import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/config.dart';
import 'data/local_store.dart';
import 'data/repositories/api_repository.dart';
import 'features/splash/splash_gate.dart';
import 'state/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    kSkipSplash ? appSystemUiStyle : splashSystemUiStyle,
  );
  final store = await DeviceStore.open();
  runApp(
    ProviderScope(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        if (AppConfig.hasBackend)
          repositoryProvider.overrideWithValue(
            ApiRepository(baseUrl: AppConfig.apiBaseUrl, store: store),
          ),
      ],
      child: const TortHouseApp(),
    ),
  );
}
