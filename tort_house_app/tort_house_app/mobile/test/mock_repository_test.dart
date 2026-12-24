import 'package:flutter_test/flutter_test.dart';
import 'package:tort_house/data/repositories/mock_repository.dart';

void main() {
  test('ichki menyu to‘liq: 13 mahsulot, 6 kategoriya, 4 filial', () async {
    final catalog = await MockRepository().getCatalog();

    expect(catalog.products, hasLength(13));
    expect(catalog.categories, hasLength(6));
    expect(catalog.branches.map((branch) => branch.id), [
      'chortoq',
      'uychi',
      'yangiqorgon',
      'uchqorgon',
    ]);
    expect(catalog.banners.map((banner) => banner.imageKey), [
      'banner_1',
      'banner_2',
      'banner_3',
      'banner_4',
    ]);
    expect(
      catalog.products
          .where((product) => product.tag != null)
          .map((product) => product.id),
      ['p1', 'p2', 'p3', 'p6'],
    );
  });

  test(
    'har bir mahsulotning kategoriyasi bor va kamida bitta filialda bor',
    () {
      const catalog = MockRepository.catalog;
      final categories = catalog.categories.map((item) => item.id).toSet();
      for (final product in catalog.products) {
        expect(categories, contains(product.categoryId), reason: product.id);
        expect(
          catalog.branches.any((branch) => product.availableIn(branch.id)),
          isTrue,
          reason: product.id,
        );
      }
    },
  );
}
