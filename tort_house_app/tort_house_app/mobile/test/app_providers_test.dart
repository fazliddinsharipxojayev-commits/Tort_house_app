import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tort_house/data/local_store.dart';
import 'package:tort_house/data/models/bakery_models.dart';
import 'package:tort_house/data/repositories/mock_repository.dart';
import 'package:tort_house/state/app_providers.dart';

void main() {
  test(
    'browse products and categories are limited to selected-branch stock',
    () {
      const catalog = Catalog(
        branches: [Branch(id: 'north', name: 'North')],
        categories: [
          Category(id: 'desserts', name: 'Desserts', imageKey: ''),
          Category(id: 'drinks', name: 'Drinks', imageKey: ''),
        ],
        products: [
          Product(
            id: 'available',
            categoryId: 'desserts',
            name: 'Available pastry',
            price: 20000,
            imageKey: '',
            description: '',
            branchPrices: {'north': null},
          ),
          Product(
            id: 'sold-out',
            categoryId: 'drinks',
            name: 'Sold out pastry',
            price: 18000,
            imageKey: '',
            description: '',
            branchPrices: const {},
          ),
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
        ['available'],
      );
      expect(
        container.read(browseCategoriesProvider).map((category) => category.id),
        ['desserts'],
      );
    },
  );
}

class _CatalogRepository extends MockRepository {
  _CatalogRepository(this._catalog);

  final Catalog _catalog;

  @override
  Catalog get initialCatalog => _catalog;

  @override
  Future<Catalog> getCatalog() async => _catalog;
}
