import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tort_house/data/models/bakery_models.dart';
import 'package:tort_house/data/repositories/mock_repository.dart';
import 'package:tort_house/features/product/product_screen.dart';
import 'package:tort_house/state/app_providers.dart';
import 'package:tort_house/widgets/qty_control.dart';

void main() {
  testWidgets(
    'configured recommendations include zero-stock products in the selected branch',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);

      const catalog = Catalog(
        branches: [Branch(id: 'north', name: 'North')],
        categories: [
          Category(id: 'sushi', name: 'Sushilar', imageKey: ''),
          Category(id: 'drinks', name: 'Coffee', imageKey: ''),
        ],
        products: [
          Product(
            id: 'sushi-product',
            categoryId: 'sushi',
            name: 'Sushi product',
            price: 60000,
            imageKey: 'product_heart_cake',
            description: '',
            branchPrices: {'north': null},
          ),
          Product(
            id: 'drink-product',
            categoryId: 'drinks',
            name: 'Recommended drink',
            price: 12000,
            imageKey: '',
            description: '',
            branchPrices: {'north': null},
            branchStock: {'north': 0},
          ),
        ],
        banners: [],
        promos: [],
      );
      final container = ProviderContainer(
        overrides: [
          repositoryProvider.overrideWithValue(_CatalogRepository(catalog)),
          settingsProvider.overrideWithValue(
            const ShopSettings(
              productRecommendations: [
                ProductRecommendationRule(
                  primaryCategoryIds: ['sushi'],
                  recommendedCategoryIds: ['drinks'],
                ),
              ],
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(branchProvider.notifier).select(catalog.branches.first);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: ProductScreen(productId: 'sushi-product'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Birga tanovvul qiling'), findsOneWidget);
      expect(find.text('Recommended drink'), findsOneWidget);
    },
  );

  testWidgets('product details scroll and dismiss downward from the image', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);

    final container = ProviderContainer(
      overrides: [
        settingsProvider.overrideWithValue(
          const ShopSettings(
            productRecommendations: [
              ProductRecommendationRule(
                primaryCategoryIds: ['tort'],
                recommendedCategoryIds: ['sh'],
              ),
            ],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    container
        .read(branchProvider.notifier)
        .select(MockRepository.branches.first);

    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => context.push('/products/p1'),
                child: const Text('Open cake'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/products/:id',
          builder: (context, state) =>
              ProductScreen(productId: state.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.tap(find.text('Open cake'));
    await tester.pumpAndSettle();

    expect(find.text('Yurakli tort "Mehr"'), findsOneWidget);
    expect(find.text("189 000 so'm"), findsOneWidget);
    expect(find.byType(QtyControl), findsNothing);
    await tester.tap(find.text('Savatga qo‘shish'));
    await tester.pumpAndSettle();
    expect(container.read(cartProvider)['p1'], 1);
    expect(find.text("Savat · 189 000 so'm"), findsOneWidget);
    await tester.tap(
      find.descendant(of: find.byType(QtyControl), matching: find.text('+')),
    );
    await tester.pumpAndSettle();
    expect(container.read(cartProvider)['p1'], 2);
    expect(find.text("Savat · 378 000 so'm"), findsOneWidget);

    final productScroll = find.byType(CustomScrollView);
    await tester.drag(productScroll, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Birga tanovvul qiling'), findsOneWidget);

    await tester.drag(productScroll, const Offset(0, 500));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('product-dismiss-area')),
      const Offset(0, 200),
    );
    await tester.pumpAndSettle();
    expect(find.text('Open cake'), findsOneWidget);
    expect(find.text('Yurakli tort "Mehr"'), findsNothing);
  });
}

class _CatalogRepository extends MockRepository {
  _CatalogRepository(this._catalog);

  final Catalog _catalog;

  @override
  Catalog get initialCatalog => _catalog;

  @override
  Future<Catalog> getCatalog() async => _catalog;
}
