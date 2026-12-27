import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tort_house/data/local_store.dart';
import 'package:tort_house/data/models/bakery_models.dart';
import 'package:tort_house/data/repositories/mock_repository.dart';
import 'package:tort_house/state/app_providers.dart';
import 'package:tort_house/widgets/bottom_sheet_host.dart';
import 'package:tort_house/widgets/product_card.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  LocalStore filledStore() => MemoryStore()
    ..write('branch', 'yangiqorgon')
    ..writeJson('cart', {'p1': 2, 'p2': 1, 'p5': 3, 'p9': 1})
    ..writeJson('customer', {
      'name': 'Muhammadyusuf Abdurahmonov',
      'phone': '+998901234567',
    })
    ..writeJson('addresses', [
      {
        'latitude': 41.0705,
        'longitude': 71.819,
        'label': 'Mustaqillik shoh ko‘chasi 125, Yangiqo‘rg‘on tumani',
        'note': '3-podyezd, 4-qavat',
      },
    ])
    ..writeJson('orders', [
      sampleOrder(status: OrderStatus.courier).toJson(),
      sampleOrder(
        status: OrderStatus.ready,
        method: OrderMethod.pickup,
        token: 'token-2',
      ).toJson(),
      sampleOrder(status: OrderStatus.cancelled, token: 'token-3').toJson(),
    ])
    ..writeJson('favourites', ['p1', 'p2']);

  const paths = [
    '/',
    '/menu',
    '/categories/tort',
    '/categories/yoq',
    '/products/p1',
    '/products/yoq',
    '/cart',
    '/checkout',
    '/address',
    '/addresses',
    '/custom-cake',
    '/orders',
    '/orders/token-1',
    '/orders/token-2',
    '/orders/token-3',
    '/orders/yoq',
    '/favourites',
    '/promos',
    '/profile',
  ];

  testWidgets('profile shows the selected delivery area and map coordinates', (
    tester,
  ) async {
    final store = MemoryStore()
      ..writeJson('addresses', [
        {
          'latitude': 41.0705,
          'longitude': 71.819,
          'label': 'Navro‘z ko‘chasi 5, Chortoq',
          'zone_id': 'koroskon',
        },
      ]);
    await pumpApp(
      tester,
      path: '/profile',
      store: store,
      zones: {
        'chortoq': [
          const DeliveryZone(id: 'koroskon', name: 'Koroskon', fee: 0),
        ],
      },
    );

    expect(find.text('Koroskon · Navro‘z ko‘chasi 5, Chortoq'), findsOneWidget);
    expect(find.text('41.07050, 71.81900'), findsOneWidget);
  });

  testWidgets('saved addresses display the shared configured location', (
    tester,
  ) async {
    final store = MemoryStore()
      ..writeJson('addresses', [
        {
          'latitude': 41.0705,
          'longitude': 71.819,
          'label': 'Navro‘z ko‘chasi 5, Chortoq',
          'zone_id': 'north-town',
        },
      ]);
    await pumpApp(
      tester,
      path: '/addresses',
      store: store,
      settings: const ShopSettings(
        deliveryLocations: [
          DeliveryZone(id: 'north-town', name: 'North Town', fee: 18000),
        ],
      ),
    );

    expect(
      find.text('North Town · Navro‘z ko‘chasi 5, Chortoq'),
      findsOneWidget,
    );
  });

  testWidgets('loyalty card is absent from home, promotions, and profile', (
    tester,
  ) async {
    for (final path in ['/', '/promos', '/profile']) {
      await pumpApp(tester, path: path);
      expect(find.text('Bonus kartangizni oching'), findsNothing, reason: path);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    }
  });

  // Toshib ketgan matn yoki qator bo‘lsa, Flutter testni o‘zi yiqitadi.
  for (final (name, size, scale) in [
    ('kichik telefon, katta shrift', const Size(320, 568), 1.4),
    ('oddiy telefon', const Size(360, 740), 1.0),
    ('planshet', const Size(800, 1200), 1.0),
  ]) {
    testWidgets('hamma sahifa sig‘adi: $name', (tester) async {
      for (final path in paths) {
        for (final store in [MemoryStore(), filledStore()]) {
          await pumpApp(
            tester,
            path: path,
            size: size,
            textScale: scale,
            store: store,
          );
          expect(tester.takeException(), isNull, reason: path);
          final scrollable = find.byWidgetPredicate(
            (widget) => widget is Scrollable && widget.axis == Axis.vertical,
          );
          if (scrollable.evaluate().isNotEmpty) {
            for (var i = 0; i < 4; i++) {
              await tester.drag(
                scrollable.first,
                const Offset(0, -500),
                warnIfMissed: false,
              );
              await tester.pump(const Duration(milliseconds: 300));
            }
          }
          expect(tester.takeException(), isNull, reason: '$path pastida');
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 3));
        }
      }
    });
  }

  testWidgets('oynalar kichik ekranda klaviatura bilan ham sig‘adi', (
    tester,
  ) async {
    await pumpApp(
      tester,
      path: '/profile',
      size: const Size(320, 568),
      textScale: 1.4,
    );
    await tester.tap(find.text('Telefon raqam bilan kirish'));
    await settle(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await settle(tester);
    expect(find.byType(CustomerFields), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'menyu faqat tanlangan filial assortimentidagi mahsulotlarni ko‘rsatadi',
    (tester) async {
      final app = await pumpApp(tester, path: '/menu', branch: 'yangiqorgon');
      final products = app.container.read(allProductsProvider);
      final branchProducts = products.values.where(
        (product) => product.availableIn('yangiqorgon'),
      );
      expect(
        app.container.read(browseProductsProvider).map((product) => product.id),
        unorderedEquals(branchProducts.map((product) => product.id)),
      );
      final branchCategoryIds = branchProducts
          .map((product) => product.categoryId)
          .toSet();
      expect(
        app.container
            .read(browseCategoriesProvider)
            .map((category) => category.id),
        unorderedEquals(
          app.container
              .read(categoriesProvider)
              .where((category) => branchCategoryIds.contains(category.id))
              .map((category) => category.id),
        ),
      );
      expect(products['p2']!.availableIn('yangiqorgon'), isFalse);
      expect(
        app.container
            .read(browseProductsProvider)
            .any((product) => product.id == 'p2'),
        isFalse,
      );

      await settle(tester);
      app.router.go('/categories/sh');
      await settle(tester);
      expect(find.text('Kategoriya topilmadi'), findsOneWidget);
      expect(find.text('Cheesecake "Nyu-York"'), findsNothing);
    },
  );

  testWidgets(
    'tort buyurtmasi filial qoldig‘idan qat’i nazar mahsulot ko‘rsatadi',
    (tester) async {
      await pumpApp(
        tester,
        path: '/custom-cake',
        branch: 'yangiqorgon',
        settings: const ShopSettings(cakeOrderCategoryIds: ['sh']),
      );

      expect(find.text('Cheesecake "Nyu-York"'), findsOneWidget);
    },
  );

  testWidgets('mos asosiy kategoriya bo‘lmasa tavsiya bo‘limi ko‘rinmaydi', (
    tester,
  ) async {
    await pumpApp(tester, path: '/products/p1');

    expect(find.text('Birga tanovvul qiling'), findsNothing);
  });

  testWidgets('tavsiya faqat admin tanlagan kategoriyalardan olinadi', (
    tester,
  ) async {
    await pumpApp(
      tester,
      path: '/products/p1',
      settings: const ShopSettings(
        productRecommendations: [
          ProductRecommendationRule(
            primaryCategoryIds: ['tort'],
            recommendedCategoryIds: ['sh'],
          ),
        ],
      ),
    );

    expect(find.text('Birga tanovvul qiling'), findsOneWidget);
    expect(find.text('Cheesecake "Nyu-York"'), findsOneWidget);
    expect(find.text('Qahva'), findsNothing);
  });

  testWidgets('mahsulot sahifasida filiallardagi qoldiq ro‘yxati yo‘q', (
    tester,
  ) async {
    final products = [
      for (final product in MockRepository.products)
        if (product.id != 'p1') product,
      const Product(
        id: 'p1',
        categoryId: 'tort',
        name: 'Yurakli tort "Mehr"',
        price: 189000,
        imageKey: 'product_heart_cake',
        description: '',
        branchPrices: {'chortoq': null},
        branchStock: {'chortoq': 5, 'uychi': 2},
      ),
    ];
    await pumpApp(tester, path: '/products/p1', products: products);

    expect(find.text('Filiallarda hozir'), findsNothing);
  });

  testWidgets('mahsulot kartasida filial qoldig‘idan ortiq qo‘shib bo‘lmaydi', (
    tester,
  ) async {
    const product = Product(
      id: 'p1',
      categoryId: 'tort',
      name: 'Yurakli tort "Mehr"',
      price: 189000,
      imageKey: 'product_heart_cake',
      description: '',
      branchPrices: {'chortoq': null},
      branchStock: {'chortoq': 5},
    );
    final store = MemoryStore()
      ..write('branch', 'chortoq')
      ..writeJson('cart', {'p1': 4});
    final app = await pumpApp(
      tester,
      path: '/categories/tort',
      products: [product],
      store: store,
    );
    final addButton = find.descendant(
      of: find.byType(ProductCard),
      matching: find.bySemanticsLabel('Savatga qo‘shish'),
    );

    await tester.tap(addButton);
    await settle(tester);
    expect(app.container.read(cartProvider)['p1'], 5);

    await tester.tap(addButton);
    await settle(tester);
    expect(app.container.read(cartProvider)['p1'], 5);
  });

  testWidgets('buyurtmani bekor qilish', (tester) async {
    final app = await pumpApp(tester, size: const Size(390, 1600));
    final draft = OrderDraft(
      token: newToken(),
      method: OrderMethod.pickup,
      branch: branch('chortoq'),
      customer: const Customer(name: 'Ali', phone: '+998901234567'),
      payment: 'Naqd',
      lines: const [
        OrderLine(productId: 'p2', quantity: 1, name: 'Keks', price: 34000),
      ],
      itemsTotal: 34000,
      deliveryFee: 0,
      discount: 0,
      wantedDate: '2026-12-25',
      wantedTime: '10:00',
    );
    await app.container.read(ordersProvider.notifier).submit(draft);
    app.router.go('/orders/${draft.token}');
    await settle(tester);
    await tester.tap(find.text('Buyurtmani bekor qilish'));
    await settle(tester);
    await tester.tap(find.text('Bekor qilish'));
    await settle(tester);
    expect(
      app.container.read(ordersProvider).single.status,
      OrderStatus.cancelled,
    );
    expect(find.text('Qayta buyurtma berish'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
