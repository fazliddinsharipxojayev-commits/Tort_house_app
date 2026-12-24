import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tort_house/core/utils/dates.dart';
import 'package:tort_house/data/models/bakery_models.dart';
import 'package:tort_house/data/repositories/repository.dart';
import 'package:tort_house/state/app_providers.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<AppUnderTest> openCheckout(
    WidgetTester tester, {
    String branchId = 'chortoq',
    DeliveryAddress? address = home,
    Map<String, int> cart = const {'p1': 1},
    ShopSettings settings = const ShopSettings(),
  }) => pumpApp(
    tester,
    settings: settings,
    path: '/checkout',
    size: const Size(390, 2400),
    before: (container) {
      container
          .read(orderMethodProvider.notifier)
          .setMethod(OrderMethod.delivery);
      container.read(branchProvider.notifier).select(branch(branchId));
      container.read(cartProvider.notifier).replace(cart);
      if (address != null) {
        container.read(addressesProvider.notifier).select(address);
      }
    },
  );

  Future<void> fillAndSend(WidgetTester tester) async {
    await tester.enterText(find.byKey(const ValueKey('customer-name')), 'Ali');
    await tester.enterText(
      find.byKey(const ValueKey('customer-phone')),
      '901234567',
    );
    await selectFirstCheckoutTime(tester);
    await settle(tester);
    await tester.tap(find.textContaining('Buyurtma berish'));
    await settle(tester);
  }

  testWidgets('olib ketishda manzil va yetkazish puli yo‘qoladi', (
    tester,
  ) async {
    await openCheckout(tester);
    expect(find.text('Yetkazib berish manzili'), findsOneWidget);
    expect(find.text("15 000 so'm"), findsOneWidget);

    await tester.tap(find.text('Olib ketish'));
    await settle(tester);
    expect(find.text('Yetkazib berish manzili'), findsNothing);
    // Hisobda yetkazish qatori qolmaydi, faqat yuqoridagi tanlov tugmasi turadi.
    expect(find.text('Yetkazib berish'), findsOneWidget);
    expect(find.text("15 000 so'm"), findsNothing);
    expect(find.text('Bepul'), findsNothing);

    await tester.tap(find.text('Yetkazib berish').first);
    await settle(tester);
    expect(find.text('Yetkazib berish manzili'), findsOneWidget);
    expect(find.text("15 000 so'm"), findsOneWidget);
  });

  testWidgets('payment options and checkout fields follow selected method', (
    tester,
  ) async {
    await openCheckout(tester);
    expect(find.text('Karta'), findsOneWidget);
    expect(find.text('Naqd'), findsNothing);
    expect(find.text('Promokod'), findsNothing);
    expect(find.byKey(const ValueKey('promo-code')), findsNothing);
    expect(find.text('Izoh'), findsOneWidget);

    await tester.tap(find.text('Olib ketish'));
    await settle(tester);
    expect(find.text('Naqd'), findsOneWidget);
    expect(find.text('Karta'), findsOneWidget);
    expect(find.text('Payme'), findsNothing);
    expect(find.text('Click'), findsNothing);
  });

  testWidgets('checkout method indicator slides between choices', (
    tester,
  ) async {
    final app = await openCheckout(tester);
    final indicator = find.byKey(const ValueKey('checkout-method-indicator'));
    final deliveryRect = tester.getRect(indicator);
    await tester.tap(find.text('Olib ketish'));
    expect(app.container.read(orderMethodProvider), OrderMethod.pickup);
    await tester.pumpAndSettle();
    final movingRect = tester.getRect(indicator);
    expect(movingRect.left, greaterThan(deliveryRect.left));
    await tester.pumpAndSettle();
  });

  testWidgets('bo‘sh maydonlar bilan buyurtma yuborilmaydi', (tester) async {
    final app = await openCheckout(tester, address: null);
    await tester.tap(find.textContaining('Buyurtma berish'));
    await settle(tester);

    expect(app.repository.sent, isEmpty);
    expect(find.text('Manzilni kartadan tanlang.'), findsOneWidget);
    expect(find.text('Ismingizni yozing'), findsOneWidget);
    expect(find.text('Soatni tanlang'), findsOneWidget);
  });

  testWidgets('to‘liq buyurtma yuboriladi va savat bo‘shaydi', (tester) async {
    final app = await openCheckout(tester, cart: {'p1': 1, 'p2': 2});
    app.container.read(promoCodeProvider.notifier).set('TORT15');
    await settle(tester);
    await fillAndSend(tester);

    final draft = app.repository.sent.single;
    expect(draft.customer.phone, '+998901234567');
    expect(draft.address?.latitude, home.latitude);
    expect(draft.itemsTotal, 189000 + 2 * 34000);
    expect(draft.discount, 38550);
    expect(draft.total, 257000 - 38550 + 15000);
    final readyAt = DateTime.parse(
      '${draft.wantedDate}T${draft.wantedTime}:00',
    );
    expect(
      readyAt.difference(tashkentNow()).inMinutes,
      greaterThanOrEqualTo(119),
    );
    expect(app.container.read(cartProvider), isEmpty);
    expect(app.container.read(promoCodeProvider), isNull);
    expect(app.container.read(customerProvider)?.name, 'Ali');
    expect(app.path, '/orders/${draft.token}?new=1');
    expect(find.text('Buyurtma yuborildi!'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('internet uzilsa savat qoladi, qayta yuborishda kalit o‘sha', (
    tester,
  ) async {
    final app = await openCheckout(tester);
    app.repository.failures.add(OrderFailure.offline);
    await fillAndSend(tester);

    expect(app.container.read(cartProvider), {'p1': 1});
    expect(find.text('Telegram orqali yuborish'), findsOneWidget);

    await tester.tap(find.textContaining('Buyurtma berish'));
    await settle(tester);
    expect(app.repository.sent, hasLength(2));
    expect(app.repository.sent[0].token, app.repository.sent[1].token);
    expect(app.container.read(ordersProvider), hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('juda uzoq manzilga yetkazib berilmaydi', (tester) async {
    final app = await openCheckout(
      tester,
      settings: const ShopSettings(deliveryRadiusKm: 15),
      address: const DeliveryAddress(
        latitude: 41.311,
        longitude: 69.279,
        label: 'Toshkent',
      ),
    );
    await fillAndSend(tester);
    expect(app.repository.sent, isEmpty);
    expect(find.text(const OrderFailure('TOO_FAR').message), findsOneWidget);
  });

  testWidgets('buyurtma qabul qilish o‘chirilsa, faqat Telegram qoladi', (
    tester,
  ) async {
    await openCheckout(
      tester,
      settings: const ShopSettings(ordersEnabled: false),
    );
    expect(find.text('Telegram orqali yuborish'), findsOneWidget);
    expect(find.textContaining('Buyurtma berish'), findsNothing);
  });
}
