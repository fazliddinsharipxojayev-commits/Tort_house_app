import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tort_house/core/utils/order_text.dart';
import 'package:tort_house/data/models/bakery_models.dart';
import 'package:tort_house/data/repositories/repository.dart';
import 'package:tort_house/state/app_providers.dart';

import 'helpers.dart';

const muchum = DeliveryZone(id: 'chortoq-muchum', name: 'Muchum', fee: 15000);
const oqYol = DeliveryZone(id: 'chortoq-oq-yol', name: 'Oq yo‘l', fee: 30000);
const guldurov = DeliveryZone(
  id: 'chortoq-guldurov',
  name: 'Guldurov',
  fee: 50000,
);
final many = [
  muchum,
  oqYol,
  guldurov,
  for (var i = 1; i <= 12; i++)
    DeliveryZone(id: 'chortoq-joy-$i', name: '$i-joy', fee: 30000),
];

void main() {
  setUpAll(loadAppFonts);

  Future<AppUnderTest> openCheckout(
    WidgetTester tester, {
    DeliveryAddress address = home,
    ShopSettings settings = const ShopSettings(),
  }) => pumpApp(
    tester,
    path: '/checkout',
    size: const Size(390, 2400),
    settings: settings,
    zones: {
      'chortoq': const [muchum, oqYol, guldurov],
    },
    before: (container) {
      container.read(cartProvider.notifier).replace({'p2': 1});
      container.read(addressesProvider.notifier).select(address);
    },
  );

  testWidgets('narx tanlangan joyga qarab o‘zgaradi va bazaga boradi', (
    tester,
  ) async {
    final app = await openCheckout(tester);
    final price = app.container.read(cartSummaryProvider).itemsTotal;
    expect(find.text('Manzilingiz nomini kiriting'), findsOneWidget);
    expect(find.text('joyga qarab'), findsOneWidget);

    await tester.tap(find.text('Manzilingiz nomini kiriting'));
    await settle(tester);
    // Ro‘yxat narxlar bo‘yicha guruhlangan.
    for (final text in ["15 000 so'm", "30 000 so'm", "50 000 so'm"]) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('zone-search')), findsNothing);
    await tester.tap(find.text('Guldurov'));
    await settle(tester);
    expect(find.text("50 000 so'm"), findsOneWidget);
    await tester.tap(find.text('Shu manzilni tanlash'));
    await settle(tester);
    expect(find.text("50 000 so'm"), findsNWidgets(2));
    expect(find.text('joyga qarab'), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('customer-name')), 'Ali');
    await tester.enterText(
      find.byKey(const ValueKey('customer-phone')),
      '901234567',
    );
    await tester.tap(find.textContaining('Buyurtma berish'));
    await settle(tester);
    if (app.repository.sent.isEmpty) {
      await selectFirstCheckoutTime(tester);
      await settle(tester);
      await tester.tap(find.textContaining('Buyurtma berish'));
      await settle(tester);
    }
    final draft = app.repository.sent.single;
    expect(draft.deliveryFee, 50000);
    expect(draft.toPayload()['zone_id'], 'chortoq-guldurov');
    expect(draft.toPayload()['expected_total'], price + 50000);
    expect(orderMessage(draft), contains('Joyi: Guldurov'));
    expect(find.textContaining('Guldurov, Navro‘z'), findsOneWidget);
  });

  testWidgets('joy tanlanmasa buyurtma ketmaydi', (tester) async {
    final app = await openCheckout(tester);
    await tester.tap(find.textContaining('Buyurtma berish'));
    await settle(tester);
    expect(app.repository.sent, isEmpty);
    expect(find.text(const OrderFailure('BAD_ZONE').message), findsOneWidget);
  });

  testWidgets('olib ketishda joy so‘ralmaydi, umumiy masofa chegarasi '
      'ro‘yxatli filialga tegishli emas', (tester) async {
    await openCheckout(
      tester,
      address: const DeliveryAddress(
        latitude: 41.3,
        longitude: 71.8190,
        label: 'Uzoq joy',
        zoneId: 'chortoq-muchum',
      ),
      settings: const ShopSettings(deliveryRadiusKm: 5),
    );
    expect(find.text(const OrderFailure('TOO_FAR').message), findsNothing);
    expect(find.text("15 000 so'm"), findsNWidgets(2));
    await tester.tap(find.text('Olib ketish'));
    await settle(tester);
    expect(find.text('Muchum'), findsNothing);
    expect(find.text("15 000 so'm"), findsNothing);
  });

  testWidgets('eski joy boshqa filialda ishlamaydi', (tester) async {
    final app = await openCheckout(
      tester,
      address: home.withZone('uychi-markaz'),
    );
    expect(find.text('Manzilingiz nomini kiriting'), findsOneWidget);
    // Ro‘yxati yo‘q filialda umumiy narx qoladi.
    app.container.read(branchProvider.notifier).select(branch('uychi'));
    await settle(tester);
    expect(find.text('Manzilingiz nomini kiriting'), findsNothing);
    expect(find.text("15 000 so'm"), findsOneWidget);
  });

  testWidgets('kartada joy belgilangach mahalla so‘raladi', (tester) async {
    final app = await pumpApp(
      tester,
      path: '/address',
      zones: {'chortoq': many},
    );
    await tester.tap(find.text('Shu yerga yetkazilsin'));
    await settle(tester);
    expect(find.text('Qayerga yetkazamiz?'), findsOneWidget);
    // Yopib yuborsa, manzil joysiz saqlanib qolmaydi.
    await tester.tapAt(const Offset(195, 20));
    await settle(tester);
    expect(app.container.read(deliveryAddressProvider), isNull);

    await tester.tap(find.text('Shu yerga yetkazilsin'));
    await settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('zone-search')),
      "oq yo'l",
    );
    await settle(tester);
    expect(find.text('Muchum'), findsNothing);
    await tester.tap(find.text('Oq yo‘l'));
    await settle(tester, 40);
    await tester.tap(find.text('Shu manzilni tanlash'));
    await settle(tester);
    final saved = app.container.read(deliveryAddressProvider);
    expect(saved?.zoneId, oqYol.id);
    expect(DeliveryAddress.fromJson(saved!.toJson()).zoneId, oqYol.id);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('ro‘yxatda yo‘q joy: bog‘lanish yo‘li ko‘rinadi', (tester) async {
    await pumpApp(tester, path: '/address', zones: {'chortoq': many});
    await tester.tap(find.text('Manzilingiz nomini kiriting'));
    await settle(tester);
    await tester.enterText(find.byKey(const ValueKey('zone-search')), 'zzz');
    await settle(tester);
    expect(find.text('Ro‘yxatda bunday joy topilmadi'), findsOneWidget);
    await tester.tap(find.text('Joyingiz yo‘qmi? Bizdan so‘rang'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Telegram'), findsWidgets);
  });

  testWidgets('kichik telefon va katta yozuvda sig‘adi', (tester) async {
    await pumpApp(
      tester,
      path: '/address',
      size: const Size(320, 568),
      textScale: 1.3,
      zones: {'chortoq': many},
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Shu yerga yetkazilsin'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Qayerga yetkazamiz?'), findsOneWidget);
  });
}
