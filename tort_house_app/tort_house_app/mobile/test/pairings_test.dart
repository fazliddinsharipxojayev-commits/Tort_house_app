import 'package:flutter/foundation.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tort_house/data/models/bakery_models.dart';
import 'package:tort_house/data/pairings.dart';
import 'package:tort_house/data/local_store.dart';
import 'package:tort_house/widgets/product_card.dart';

import 'helpers.dart';

Category _category(String id, {int leadDays = 0}) => Category.fromJson({
  'id': id,
  'name': id,
  'image_key': '',
  'lead_days': leadDays,
  'sort_order': 0,
});

Product _product(String id, String category, {String image = ''}) =>
    Product.fromJson({
      'id': id,
      'category_id': category,
      'name': id,
      'price': 1000,
      'image_url': image,
      'branches': const <Object>[],
    });

void main() {
  final categories = [
    _category('tort', leadDays: 2),
    _category('pir'),
    _category('sh'),
    _category('ich'),
  ];
  final products = [
    for (var i = 0; i < 6; i++) _product('t$i', 'tort'),
    for (var i = 0; i < 9; i++) _product('p$i', 'pir'),
    for (var i = 0; i < 2; i++) _product('s$i', 'sh'),
    for (var i = 0; i < 9; i++) _product('i$i', 'ich'),
  ];
  List<String> ids(List<Product> list) => [for (final item in list) item.id];

  test('coffee is paired with ready desserts, never with preorder cakes', () {
    expect(
      ids(
        pairings(products, categories, withCategories: {'ich'}, except: {'i0'}),
      ),
      ['p0', 's0', 'p1', 's1', 'p2', 'p3', 'p4', 'p5'],
    );
  });

  test('cake is paired with a mix of drinks and desserts', () {
    expect(
      ids(pairings(products, categories, withCategories: {'tort'}, limit: 4)),
      ['p0', 's0', 'i0', 'p1'],
    );
  });

  test(
    'category recommendations include every product in selected category order',
    () {
      final recommendedProducts = [
        for (var i = 0; i < 9; i++) _product('first-$i', 'first'),
        for (var i = 0; i < 3; i++) _product('second-$i', 'second'),
      ];

      expect(
        ids(recommendFromCategories(recommendedProducts, ['second', 'first'])),
        [
          'second-0',
          'second-1',
          'second-2',
          'first-0',
          'first-1',
          'first-2',
          'first-3',
          'first-4',
          'first-5',
          'first-6',
          'first-7',
          'first-8',
        ],
      );
    },
  );

  test('cakes fill the row only when nothing ready is left', () {
    expect(
      ids(
        pairings(
          products,
          categories,
          withCategories: {'pir', 'sh', 'ich'},
          limit: 3,
        ),
      ),
      ['t0', 't1', 't2'],
    );
    expect(pairings(const [], categories, withCategories: {'tort'}), isEmpty);
  });

  test(
    'food pairings prioritize pictured drink categories in the requested order',
    () {
      final drinks = [
        _category('coffee', leadDays: 2),
        _category('iced-coffee'),
        _category('milkshake'),
        _category('tea'),
        _category('lemonade'),
        _category('drinks'),
        _category('unrelated'),
      ];
      final items = [
        _product('other', 'unrelated', image: 'other.webp'),
        _product('drink', 'drinks', image: 'drink.webp'),
        _product('lemonade', 'lemonade', image: 'lemonade.webp'),
        _product('missing-photo', 'coffee'),
        _product('tea', 'tea', image: 'tea.webp'),
        _product('shake', 'milkshake', image: 'shake.webp'),
        _product('iced', 'iced-coffee', image: 'iced.webp'),
        _product('coffee', 'coffee', image: 'coffee.webp'),
      ];

      expect(
        ids(
          pairings(
            items,
            drinks,
            withCategories: {'tort'},
            drinksFirst: true,
            requireImages: true,
          ),
        ),
        ['coffee', 'iced', 'shake', 'tea', 'lemonade', 'drink'],
      );
    },
  );

  testWidgets('menu tab leads out of a category', (tester) async {
    final app = await pumpApp(tester, path: '/categories/tort');
    await tester.tap(find.byKey(const ValueKey('nav-geometry-1')));
    await settle(tester);
    expect(app.path, '/menu');
  });

  testWidgets('menu shows categories without listing their product cards', (
    tester,
  ) async {
    await pumpApp(tester, path: '/menu');

    expect(find.text('Menyu'), findsWidgets);
    expect(find.byType(ProductCard), findsNothing);
    expect(find.text('Yurakli tort "Mehr"'), findsNothing);
  });

  testWidgets('cart does not show product recommendations', (tester) async {
    final store = MemoryStore()..writeJson('cart', {'p1': 1});
    await pumpApp(tester, path: '/cart', store: store);

    expect(find.text('Savat'), findsOneWidget);
    expect(find.text('Birga tanovvul qiling'), findsNothing);
  });
}
