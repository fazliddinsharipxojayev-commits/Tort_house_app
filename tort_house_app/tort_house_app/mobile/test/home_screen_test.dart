import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tort_house/data/models/bakery_models.dart'
    show OrderMethod, ShopSettings;
import 'package:tort_house/features/custom_cake/custom_cake_screen.dart';
import 'package:tort_house/features/home/home_screen.dart';
import 'package:tort_house/state/app_providers.dart';
import 'package:tort_house/widgets/hero_banner.dart';

import 'helpers.dart';

void main() {
  testWidgets(
    'home opens with the hero and carousel dots instead of spinners',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: Scaffold(body: HomeScreen())),
        ),
      );

      expect(find.byType(HeroBanner), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      for (var index = 0; index < 4; index++) {
        expect(find.byKey(ValueKey('hero-dot-$index')), findsOneWidget);
      }
    },
  );

  testWidgets('delivery opens its page on the first tap', (tester) async {
    final app = await pumpApp(tester);
    final button = find.byKey(const ValueKey('service-delivery'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await settle(tester);

    expect(app.path, '/address');
    expect(app.container.read(orderMethodProvider), OrderMethod.delivery);
  });

  testWidgets('service cards keep pickup and cake stacked beside delivery', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(360, 844));
    final block = tester.getRect(find.byKey(const ValueKey('service-tiles')));
    final scale = block.width / 1231;
    final pickup = tester.getRect(find.byKey(const ValueKey('service-pickup')));
    final cake = tester.getRect(
      find.byKey(const ValueKey('service-custom-cake')),
    );
    final delivery = tester.getRect(
      find.byKey(const ValueKey('service-delivery')),
    );

    expect(block.height, closeTo(block.width * 645 / 1231, 0.5));
    expect(pickup.left, closeTo(block.left, 0.5));
    expect(pickup.top, closeTo(block.top, 0.5));
    expect(pickup.width, closeTo(591 * scale, 0.5));
    expect(pickup.height, closeTo(308 * scale, 0.5));
    expect(cake.left, closeTo(block.left, 0.5));
    expect(cake.top, closeTo(block.top + 336 * scale, 0.5));
    expect(cake.height, closeTo(309 * scale, 0.5));
    expect(delivery.left, closeTo(block.left + 619 * scale, 0.5));
    expect(delivery.top, closeTo(block.top, 0.5));
    expect(delivery.width, closeTo(612 * scale, 0.5));
    expect(delivery.height, closeTo(block.height, 0.5));
  });

  testWidgets('pickup opens the branch picker on the first tap', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    final button = find.byKey(const ValueKey('service-pickup'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await settle(tester);

    expect(app.container.read(orderMethodProvider), OrderMethod.pickup);
    expect(find.text('Filialni tanlang'), findsOneWidget);
  });

  testWidgets('special cake opens its page on the first tap', (tester) async {
    final app = await pumpApp(tester);
    final button = find.byKey(const ValueKey('service-custom-cake'));
    final scrollable = find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        )
        .first;
    await tester.drag(scrollable, const Offset(0, -420));
    await settle(tester);
    await tester.tap(button);
    await settle(tester);

    expect(app.path, '/custom-cake');
  });

  testWidgets('cake order page shows available cakes and its 24-hour time', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      path: '/custom-cake',
      settings: const ShopSettings(cakeOrderCategoryIds: ['tort']),
    );

    expect(app.container.read(settingsProvider).cakeOrderCategoryIds, ['tort']);
    expect(
      app.container
          .read(visibleCategoriesProvider)
          .map((category) => category.id),
      contains('tort'),
    );

    expect(find.byType(CustomCakeScreen), findsOneWidget);
    expect(find.text('Tort buyurtma qilish'), findsOneWidget);
    expect(find.text('Tortlar'), findsAtLeastNWidgets(2));
    expect(find.byKey(const ValueKey('cake-product-p1')), findsOneWidget);
    final scrollable = find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        )
        .first;
    await tester.drag(scrollable, const Offset(0, -1200));
    await settle(tester);
    expect(
      find.textContaining('Zakaz tortlar 24 soatdan keyin'),
      findsOneWidget,
    );
    expect(find.textContaining('Eng yaqin vaqt:'), findsOneWidget);
  });

  testWidgets('cake order page is blocked when admin disables it', (
    tester,
  ) async {
    await pumpApp(
      tester,
      path: '/custom-cake',
      settings: const ShopSettings(cakeOrdersEnabled: false),
    );

    expect(
      find.text(
        'Hozircha ilovadan buyurtma qilish ishlamayapti, tez orada ishga tushadi!',
      ),
      findsOneWidget,
    );
    expect(find.text('Telegramda yozish'), findsNothing);
  });
}
