import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tort_house/core/theme/motion.dart';
import 'package:tort_house/features/splash/splash_gate.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets(
    'splash reveals logo pieces and expands a centered hole on time',
    (tester) async {
      _setScreenSize(tester);
      await tester.pumpWidget(_splashApp());
      await tester.pump();

      expect(_mask(tester).radius, 0);
      expect(_opacity(tester, 'splash-icon-opacity'), 0);

      await tester.pump(const Duration(milliseconds: 400));
      expect(_opacity(tester, 'splash-icon-opacity'), greaterThan(0));

      await tester.pump(const Duration(milliseconds: 501));
      expect(_opacity(tester, 'splash-wordmark-opacity'), greaterThan(0));

      await tester.pump(const Duration(milliseconds: 700));
      expect(_opacity(tester, 'splash-tagline-opacity'), greaterThan(0));

      await tester.pump(const Duration(milliseconds: 999));
      final iconRect = tester.getRect(
        find.byKey(const ValueKey('splash-icon')),
      );
      final wordmarkRect = tester.getRect(
        find.byKey(const ValueKey('splash-wordmark')),
      );
      final taglineRect = tester.getRect(
        find.byKey(const ValueKey('splash-tagline')),
      );
      expect(iconRect.width, 120);
      expect(iconRect.height, closeTo(104.4, 0.1));
      expect(wordmarkRect.width, 236);
      expect(wordmarkRect.height, closeTo(33.1, 0.1));
      expect(taglineRect.width, 150);
      expect(taglineRect.height, closeTo(38.8, 0.1));
      expect(wordmarkRect.top - iconRect.bottom, closeTo(20, 0.1));
      expect(taglineRect.top - wordmarkRect.bottom, closeTo(12, 0.1));
      expect((iconRect.top + taglineRect.bottom) / 2, closeTo(422, 0.1));

      await tester.pump(const Duration(milliseconds: 399));
      expect(_mask(tester).radius, 0);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 150));

      final center = _mask(tester).center;
      expect(center.dx, 195);
      expect(center.dy, 422);
      expect(_mask(tester).radius, closeTo(15.575, 0.02));

      await tester.pump(const Duration(milliseconds: 1150));
      await tester.pump();
      expect(find.byKey(const ValueKey('splash-overlay')), findsNothing);
      expect(find.byKey(const ValueKey('splash-underlay')), findsOneWidget);
    },
  );

  testWidgets('tapping the splash starts its reveal immediately', (
    tester,
  ) async {
    _setScreenSize(tester);
    await tester.pumpWidget(_splashApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));

    await tester.tap(find.byKey(const ValueKey('splash-overlay')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(_mask(tester).radius, greaterThan(0));
    expect(_mask(tester).radius, lessThan(Motion.splashDotRadius));
  });

  testWidgets('reduced motion holds a static logo then fades it away', (
    tester,
  ) async {
    _setScreenSize(tester);
    await tester.pumpWidget(_splashApp(disableAnimations: true));

    expect(_opacity(tester, 'splash-icon-opacity'), 1);
    await tester.pump(Motion.splashReducedMotionHold);
    expect(
      find.byKey(const ValueKey('splash-reduced-overlay')),
      findsOneWidget,
    );

    await tester.pump(
      Duration(
        milliseconds: Motion.splashReducedMotionFade.inMilliseconds ~/ 2,
      ),
    );
    final fade = tester.widget<FadeTransition>(
      find.byKey(const ValueKey('splash-reduced-overlay')),
    );
    expect(fade.opacity.value, closeTo(0.5, 0.05));

    await tester.pumpAndSettle();
    await tester.pump();
    expect(find.byKey(const ValueKey('splash-reduced-overlay')), findsNothing);
    expect(find.byKey(const ValueKey('splash-underlay')), findsOneWidget);
  });

  testWidgets('reveal covers the corners on small and large phone screens', (
    tester,
  ) async {
    for (final size in [const Size(360, 640), const Size(430, 932)]) {
      _setScreenSize(tester, size);
      await tester.pumpWidget(_splashApp(size: size, key: ValueKey(size)));
      for (var frame = 0; frame < 52; frame++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      await tester.pump(const Duration(milliseconds: 30));

      final painter = _mask(tester);
      final cornerDistance = math.sqrt(
        math.pow(size.width / 2, 2) + math.pow(size.height / 2, 2),
      );
      expect(painter.center, Offset(size.width / 2, size.height / 2));
      expect(painter.radius, greaterThan(cornerDistance));
    }
  });

  testWidgets('starts revealing after the five-second preload limit', (
    tester,
  ) async {
    _setScreenSize(tester);
    final pendingPreload = Completer<void>();
    await tester.pumpWidget(
      _splashApp(preloader: (_, _) => pendingPreload.future),
    );
    await tester.pump();

    await tester.pump(Motion.splashPreloadTimeout);
    expect(_mask(tester).radius, 0);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_mask(tester).radius, greaterThan(0));

    pendingPreload.complete();
  });
}

void _setScreenSize(WidgetTester tester, [Size size = const Size(390, 844)]) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
}

Widget _splashApp({
  bool disableAnimations = false,
  Size size = const Size(390, 844),
  Key? key,
  SplashPreloader preloader = _preloadImmediately,
}) => ProviderScope(
  key: key,
  child: MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        devicePixelRatio: 1,
        disableAnimations: disableAnimations,
      ),
      child: SplashGate(
        preloader: preloader,
        child: ColoredBox(
          key: ValueKey('splash-underlay'),
          color: Colors.white,
        ),
      ),
    ),
  ),
);

double _opacity(WidgetTester tester, String key) =>
    tester.widget<Opacity>(find.byKey(ValueKey(key))).opacity;

SplashMaskPainter _mask(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(find.byKey(const ValueKey('splash-cover')))
            .painter!
        as SplashMaskPainter;

Future<void> _preloadImmediately(BuildContext context, WidgetRef ref) async {}
