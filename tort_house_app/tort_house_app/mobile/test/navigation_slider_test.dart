import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tort_house/state/app_providers.dart';
import 'package:tort_house/data/local_store.dart';
import 'package:tort_house/core/theme/motion.dart';
import 'package:tort_house/widgets/app_shell.dart';
import 'package:tort_house/widgets/pill_nav.dart';
import 'package:tort_house/core/theme/colors.dart';

void main() {
  testWidgets('navigation stays opaque above content extended behind it', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // Filial tanlanmagan bo‘lsa, menyu o‘rniga filial ekrani turadi.
          localStoreProvider.overrideWithValue(
            MemoryStore()..write('branch', 'chortoq'),
          ),
        ],
        child: const MaterialApp(
          home: AppShell(
            location: '/',
            child: ColoredBox(color: Colors.red),
          ),
        ),
      ),
    );

    expect(tester.widget<Scaffold>(find.byType(Scaffold)).extendBody, isTrue);
    final navBackground = tester.widget<Container>(
      find.byKey(const ValueKey('pill-nav-background')),
    );
    expect((navBackground.decoration! as BoxDecoration).color, AppColors.card);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('bottom navigation pill slides while dragging to another tab', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        ShellRoute(
          builder: (context, state, child) => Scaffold(
            body: child,
            bottomNavigationBar: SafeArea(
              top: false,
              child: PillNav(location: state.uri.path),
            ),
          ),
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const Center(child: Text('Home screen')),
            ),
            GoRoute(
              path: '/menu',
              builder: (_, _) => const Center(child: Text('Menu screen')),
            ),
            GoRoute(
              path: '/cart',
              builder: (_, _) => const Center(child: Text('Cart screen')),
            ),
            GoRoute(
              path: '/promos',
              builder: (_, _) => const Center(child: Text('Promos screen')),
            ),
            GoRoute(
              path: '/profile',
              builder: (_, _) => const Center(child: Text('Profile screen')),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    await tester.pumpAndSettle();

    for (final width in [360.0, 390.0, 430.0]) {
      tester.view.physicalSize = Size(width, 844);
      await tester.pumpAndSettle();
      for (final location in ['/', '/menu', '/cart', '/promos', '/profile']) {
        router.go(location);
        await tester.pumpAndSettle();
        final itemRects = [
          for (var index = 0; index < 5; index++)
            tester.getRect(find.byKey(ValueKey('nav-geometry-$index'))),
        ];
        final gaps = [
          for (var index = 0; index < itemRects.length - 1; index++)
            itemRects[index + 1].left - itemRects[index].right,
        ];
        for (final gap in gaps.skip(1)) {
          expect(gap, closeTo(gaps.first, 0.5));
        }
      }
    }

    tester.view.physicalSize = const Size(390, 844);
    router.go('/');
    await tester.pumpAndSettle();

    final pill = find.byKey(const ValueKey('nav-selection-pill-surface'));
    final initialRect = tester.getRect(pill);
    final navRect = tester.getRect(find.byType(PillNav));
    final start = tester.getCenter(find.text('Asosiy'));
    final gesture = await tester.startGesture(start);

    await gesture.moveTo(start + const Offset(30, 0));
    await tester.pump();
    await gesture.moveTo(Offset(navRect.right - 20, start.dy));
    await tester.pump();
    await tester.pump(
      Duration(milliseconds: Motion.navIndicatorDuration.inMilliseconds ~/ 2),
    );

    final movingRect = tester.getRect(pill);
    expect(movingRect.left, greaterThan(initialRect.left));

    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('Profile screen'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    router.go('/');
    await tester.pumpAndSettle();
    router.go('/profile');
    await tester.pump();
    for (var index = 0; index < 5; index++) {
      final icon = tester.getRect(find.byKey(ValueKey('nav-icon-box-$index')));
      expect(icon.width, 22);
      expect(icon.height, 22);
    }
    await tester.pumpAndSettle();

    router.go('/');
    await tester.pumpAndSettle();
    await tester.tapAt(Offset(navRect.right - 15, navRect.center.dy));
    await tester.pumpAndSettle();
    expect(find.text('Profile screen'), findsOneWidget);

    await tester.tapAt(Offset(navRect.left + 15, navRect.center.dy));
    await tester.pumpAndSettle();
    expect(find.text('Home screen'), findsOneWidget);

    router.go('/profile');
    await tester.pumpAndSettle();
    final menuRect = tester.getRect(
      find.byKey(const ValueKey('nav-geometry-1')),
    );
    await tester.tapAt(Offset(menuRect.right + 2, navRect.center.dy));
    await tester.pumpAndSettle();
    expect(find.text('Menu screen'), findsOneWidget);
  });
}
