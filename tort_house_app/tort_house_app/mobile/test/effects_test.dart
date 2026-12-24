import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tort_house/core/utils/dates.dart';
import 'package:tort_house/data/local_store.dart';
import 'package:tort_house/state/app_providers.dart';
import 'package:tort_house/widgets/app_icons.dart';
import 'package:tort_house/widgets/effects.dart';
import 'package:tort_house/widgets/product_card.dart';
import 'package:tort_house/widgets/snowfall.dart';

import 'helpers.dart';

Finder _plus(Finder card) => find.descendant(
  of: card,
  matching: find.byWidgetPredicate(
    (widget) => widget is AppIcon && widget.kind == AppIconKind.plus,
  ),
);

void main() {
  setUpAll(loadAppFonts);

  test('snow falls only around the New Year', () {
    expect(isSnowSeason(DateTime(2026, 12, 9)), isFalse);
    expect(isSnowSeason(DateTime(2026, 12, 10)), isTrue);
    expect(isSnowSeason(DateTime(2027, 1, 14)), isTrue);
    expect(isSnowSeason(DateTime(2027, 1, 15)), isFalse);
    expect(isSnowSeason(DateTime(2026, 7, 1)), isFalse);
  });

  testWidgets('added product flies into the bag, then the count appears', (
    tester,
  ) async {
    final app = await pumpApp(tester, path: '/categories/tort');
    final card = find.byType(ProductCard).first;
    await tester.tap(_plus(card));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(app.container.read(cartItemCountProvider), 1);
    expect(CartFlight.airborne, isTrue);
    expect(find.text('Savatga qo‘shildi'), findsNothing);
    final bag = find.byKey(const ValueKey('nav-geometry-2'));
    expect(find.descendant(of: bag, matching: find.text('1')), findsNothing);

    await settle(tester, 14);
    expect(CartFlight.airborne, isFalse);
    expect(find.descendant(of: bag, matching: find.text('1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving the page mid-flight does not break the counter', (
    tester,
  ) async {
    final app = await pumpApp(tester, path: '/categories/tort');
    await tester.tap(_plus(find.byType(ProductCard).first));
    await tester.pump(const Duration(milliseconds: 60));
    app.router.push('/checkout');
    await settle(tester, 16);
    expect(CartFlight.airborne, isFalse);
    app.router.go('/');
    await settle(tester);
    final bag = find.byKey(const ValueKey('nav-geometry-2'));
    expect(find.descendant(of: bag, matching: find.text('1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('photo grows into the product page and flies back', (
    tester,
  ) async {
    final app = await pumpApp(tester, path: '/categories/tort');
    final before = app.path;
    await tester.tap(find.byType(ProductCard).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    expect(tester.takeException(), isNull);
    await settle(tester);
    expect(app.path, startsWith('/products/'));
    app.router.pop();
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.takeException(), isNull);
    await settle(tester);
    expect(app.path, before);
  });

  testWidgets('with animations turned off nothing moves and a message shows', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpApp(tester, path: '/categories/tort');
    await tester.tap(_plus(find.byType(ProductCard).first));
    await tester.pump();
    expect(CartFlight.airborne, isFalse);
    expect(find.text('Savatga qo‘shildi'), findsOneWidget);
    await settle(tester, 30);
  });

  testWidgets('snow stops once the banner is scrolled away', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ListView(
          controller: controller,
          scrollCacheExtent: const ScrollCacheExtent.pixels(4000),
          children: const [
            SizedBox(height: 250, child: Snowfall()),
            SizedBox(height: 3000),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);
    controller.jumpTo(900);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isFalse);
    controller.jumpTo(0);
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('order confirmation gives one haptic tap', (tester) async {
    final taps = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          taps.add('${call.arguments}');
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpApp(
      tester,
      path: '/orders/token-1?new=1',
      store: MemoryStore()..writeJson('orders', [sampleOrder().toJson()]),
    );
    expect(find.text('Buyurtma yuborildi!'), findsOneWidget);
    await settle(tester, 40);
    expect(taps, ['HapticFeedbackType.mediumImpact']);
    expect(tester.takeException(), isNull);
  });
}
