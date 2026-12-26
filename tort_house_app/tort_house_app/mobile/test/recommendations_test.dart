import 'package:flutter_test/flutter_test.dart';
import 'package:tort_house/data/models/bakery_models.dart';
import 'package:tort_house/data/pairings.dart';

void main() {
  test('admin recommendation categories keep their configured order', () {
    const products = [
      Product(
        id: 'a1',
        categoryId: 'first',
        name: 'First',
        price: 10,
        imageKey: 'first.jpg',
        description: '',
      ),
      Product(
        id: 'b1',
        categoryId: 'second',
        name: 'Second',
        price: 20,
        imageKey: 'second.jpg',
        description: '',
      ),
      Product(
        id: 'a2',
        categoryId: 'first',
        name: 'First again',
        price: 11,
        imageKey: 'first-2.jpg',
        description: '',
      ),
      Product(
        id: 'empty',
        categoryId: 'third',
        name: 'No image',
        price: 30,
        imageKey: '',
        description: '',
      ),
    ];

    final result = recommendFromCategories(
      products,
      ['second', 'first', 'third'],
      except: {'b1'},
      requireImages: true,
    );

    expect(result.map((product) => product.id), ['a1', 'a2']);
  });

  test(
    'catalog settings parse shared delivery, cake, and recommendation rules',
    () {
      final catalog = Catalog.fromJson({
        'branches': [],
        'categories': [],
        'products': [],
        'banners': [],
        'promos': [],
        'settings': {
          'delivery_locations': [
            {'id': 'north-town', 'name': 'North Town', 'fee': 18000},
          ],
          'cake_orders_enabled': false,
          'cake_order_category_ids': ['cakes'],
          'product_recommendations': [
            {
              'primary_category_ids': ['cakes'],
              'recommended_category_ids': ['drinks', 'pastries'],
            },
          ],
        },
      });

      expect(catalog.settings.deliveryLocations.single.name, 'North Town');
      expect(catalog.settings.cakeOrdersEnabled, isFalse);
      expect(catalog.settings.cakeOrderCategoryIds, ['cakes']);
      expect(
        catalog.settings.productRecommendations.single.recommendedCategoryIds,
        ['drinks', 'pastries'],
      );
    },
  );
}
