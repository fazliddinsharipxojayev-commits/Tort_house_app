import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/splash_gate.dart';

class TortHouseApp extends StatelessWidget {
  const TortHouseApp({super.key, this.router, this.skipSplash = kSkipSplash});

  final GoRouter? router;
  final bool skipSplash;

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Tort House',
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    scrollBehavior: const _AppScrollBehavior(),
    routerConfig: router ?? appRouter,
    // Telefon shrifti juda katta qo‘yilganda ham kartalar buzilmasin.
    builder: (context, child) => MediaQuery.withClampedTextScaling(
      minScaleFactor: 0.9,
      maxScaleFactor: 1.25,
      child: skipSplash ? child! : SplashGate(child: child!),
    ),
  );
}

class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
