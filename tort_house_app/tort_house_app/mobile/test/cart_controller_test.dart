import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tort_house/state/app_providers.dart';

void main() {
  test('cart increments independent lines and removes a line at zero', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final cart = container.read(cartProvider.notifier);
    cart
      ..add('p1')
      ..add('p1')
      ..add('p2');

    expect(container.read(cartProvider), {'p1': 2, 'p2': 1});

    cart
      ..remove('p1')
      ..remove('p1');

    expect(container.read(cartProvider), {'p2': 1});
  });
}
