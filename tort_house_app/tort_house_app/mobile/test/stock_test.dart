import 'package:flutter_test/flutter_test.dart';
import 'package:tort_house/data/models/bakery_models.dart';
import 'package:tort_house/data/repositories/repository.dart';

void main() {
  final product = Product.fromJson({
    'id': 'p6',
    'category_id': 'pir',
    'name': 'Medovik',
    'price': 16000,
    'image_url': 'product_tart',
    'branches': [
      {'id': 'chortoq', 'price': null, 'quantity': 7},
      {'id': 'uychi', 'price': 15000, 'quantity': null},
      {'id': 'uchqorgon', 'price': null},
    ],
  });

  test('stock is read per branch', () {
    expect(product.branchStock, {'chortoq': 7});
    expect(product.forBranch('chortoq').stock, 7);
    expect(product.forBranch('uychi').stock, isNull);
    expect(product.forBranch('uychi').price, 15000);
    expect(product.forBranch('uchqorgon').stock, isNull);
    expect(product.forBranch(null).stock, isNull);
    expect(product.availableIn('yangiqorgon'), isFalse);
  });

  test('a saved copy of the menu never shows old quantities', () {
    final saved = product.forBranch('chortoq', stockKnown: false);
    expect(saved.stock, isNull);
    expect(saved.branchStock, isEmpty);
    expect(saved.price, 16000);
    expect(saved.availableIn('chortoq'), isTrue);
  });

  test('too large an order reloads the menu', () {
    const failure = OrderFailure('NOT_ENOUGH');
    expect(failure.catalogChanged, isTrue);
    expect(failure.message, contains('ertangi kunni'));
  });
}
