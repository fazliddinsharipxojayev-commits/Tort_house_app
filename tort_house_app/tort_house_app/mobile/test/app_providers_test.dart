import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tort_house/data/local_store.dart';
import 'package:tort_house/data/models/bakery_models.dart';
import 'package:tort_house/data/repositories/mock_repository.dart';
import 'package:tort_house/state/app_providers.dart';

void main() {
  test(
    'browsing is branch-specific but keeps zero-stock and unrestricted manual products',
    () {
      final catalog = Catalog(
        branches: [
          Branch(id: 'north', name: 'North'),
          Branch(id: 'south', name: 'South'),
        ],
        categories: [
          Category(id: 'desserts', name: 'Desserts', imageKey: ''),
          Category(id: 'drinks', name: 'Drinks', imageKey: ''),
          Category(id: 'manual', name: 'Manual', imageKey: ''),
          Category(id: 'empty', name: 'Empty category', imageKey: ''),
        ],
        products: [
          Product(
            id: 'chortoq-item',
            categoryId: 'desserts',
            name: 'Chortoq pastry',
            price: 20000,
            imageKey: '',
            description: '',
            branchPrices: {'north': null},
          ),
          Product(
            id: 'other-branch-item',
            categoryId: 'drinks',
            name: 'South drink',
            price: 18000,
            imageKey: '',
            description: '',
            branchPrices: {'south': null},
          ),
          Product(
            id: 'zero-stock-item',
            categoryId: 'drinks',
            name: 'Zero stock drink',
            price: 16000,
            imageKey: '',
            description: '',
            branchPrices: {'north': null},
            branchStock: {'north': 0},
          ),
          Product.fromJson({
            'id': 'manual-global',
            'category_id': 'manual',
            'name': 'Manual product',
            'price': 14000,
            'branches': null,
          }),
        ],
        banners: [],
        promos: [],
      );
      final store = MemoryStore()..write('branch', 'north');
      final container = ProviderContainer(
        overrides: [
          repositoryProvider.overrideWithValue(_CatalogRepository(catalog)),
          localStoreProvider.overrideWithValue(store),
        ],
      );
      addTearDown(container.dispose);

      expect(
        container.read(browseProductsProvider).map((product) => product.id),
        ['chortoq-item', 'zero-stock-item', 'manual-global'],
      );
      expect(
        container.read(browseCategoriesProvider).map((category) => category.id),
        ['desserts', 'drinks', 'manual'],
      );
      expect(container.read(productsProvider).map((product) => product.id), [
        'chortoq-item',
        'zero-stock-item',
        'manual-global',
      ]);
    },
  );

  test('cart quantity cannot exceed the selected branch stock', () async {
    const catalog = Catalog(
      branches: [Branch(id: 'north', name: 'North')],
      categories: [Category(id: 'cakes', name: 'Cakes', imageKey: '')],
      products: [
        Product(
          id: 'limited',
          categoryId: 'cakes',
          name: 'Limited cake',
          price: 20000,
          imageKey: '',
          description: '',
          branchPrices: {'north': null},
          branchStock: {'north': 5},
        ),
      ],
      banners: [],
      promos: [],
    );
    final store = MemoryStore()
      ..write('branch', 'north')
      ..writeJson('cart', {'limited': 4});
    final container = ProviderContainer(
      overrides: [
        repositoryProvider.overrideWithValue(_CatalogRepository(catalog)),
        localStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);

    await container.read(catalogProvider.notifier).refresh();
    container.read(cartProvider.notifier).add('limited');
    container.read(cartProvider.notifier).add('limited');

    expect(container.read(cartProvider)['limited'], 5);
  });

  test('catalog refreshes when the backend announces a saved change', () async {
    final repository = _EventCatalogRepository();
    final container = ProviderContainer(
      overrides: [
        repositoryProvider.overrideWithValue(repository),
        localStoreProvider.overrideWithValue(MemoryStore()),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(repository.close);

    container.read(catalogProvider);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    repository.catalog = const Catalog(
      branches: [],
      categories: [],
      products: [],
      banners: [],
      promos: [],
      settings: ShopSettings(bonusPercent: 9),
    );
    repository.changes.add(null);
    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(container.read(catalogProvider).catalog.settings.bonusPercent, 9);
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

class _EventCatalogRepository extends MockRepository {
  final changes = StreamController<void>.broadcast();
  Catalog catalog = const Catalog(
    branches: [],
    categories: [],
    products: [],
    banners: [],
    promos: [],
  );

  @override
  Catalog get initialCatalog => catalog;

  @override
  Future<Catalog> getCatalog() async => catalog;

  @override
  Stream<void> watchCatalogChanges() => changes.stream;

  Future<void> close() => changes.close();
}
