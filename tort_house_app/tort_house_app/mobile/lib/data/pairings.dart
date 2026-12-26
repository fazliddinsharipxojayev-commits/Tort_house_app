import 'models/bakery_models.dart';

List<Product> recommendFromCategories(
  List<Product> products,
  List<String> categoryIds, {
  Set<String> except = const {},
  int limit = 8,
  bool requireImages = false,
}) {
  final result = <Product>[];
  for (final categoryId in categoryIds) {
    for (final product in products) {
      if (product.categoryId != categoryId ||
          except.contains(product.id) ||
          (requireImages && product.imageKey.trim().isEmpty)) {
        continue;
      }
      result.add(product);
      if (result.length >= limit) return result;
    }
  }
  return result;
}

/// «Birga tanovvul qiling»: qahvaga pirojniy, tortga ichimlik.
///
/// Darrov olsa bo‘ladigan mahsulotlar oldin turadi (kofe yoniga 2 kun oldin
/// buyurtma qilinadigan tort taklif qilinmaydi) va bo‘limlar navbatma-navbat
/// keladi, bitta bo‘lim qatorni to‘ldirib qo‘ymaydi.
bool isBeverageCategory(Category category) {
  final name = '${category.id} ${category.name}'.toLowerCase();
  return _drinkPriority(name) != null;
}

int? _drinkPriority(String name) {
  final hasCoffee =
      name.contains('coffee') ||
      name.contains('kofe') ||
      name.contains('qahva');
  if (hasCoffee && (name.contains('ice') || name.contains('muz'))) return 1;
  if (hasCoffee) return 0;
  if (name.contains('milkshake') ||
      name.contains('milk shake') ||
      name.contains('kokteyl')) {
    return 2;
  }
  if (name.contains('tea') || name.contains('choy')) return 3;
  if (name.contains('lemonade') || name.contains('limonad')) return 4;
  if (name.contains('drink') || name.contains('ichimlik')) return 5;
  return null;
}

List<Product> pairings(
  List<Product> products,
  List<Category> categories, {
  required Set<String> withCategories,
  Set<String> except = const {},
  int limit = 8,
  bool drinksFirst = false,
  bool requireImages = false,
}) {
  final drinkCategories =
      [
        for (var index = 0; index < categories.length; index++)
          if (_drinkPriority(
                '${categories[index].id} ${categories[index].name}'
                    .toLowerCase(),
              )
              case final priority?)
            (category: categories[index], priority: priority, index: index),
      ]..sort((a, b) {
        final byPriority = a.priority.compareTo(b.priority);
        return byPriority != 0 ? byPriority : a.index.compareTo(b.index);
      });
  final drinkIds = {for (final item in drinkCategories) item.category.id};
  final ready = {
    for (final category in categories)
      if (category.leadDays == 0) category.id,
  };
  final groups = <String, List<Product>>{};
  final preorder = <Product>[];
  for (final product in products) {
    if (except.contains(product.id) ||
        withCategories.contains(product.categoryId) ||
        (drinksFirst && !drinkIds.contains(product.categoryId)) ||
        (requireImages && product.imageKey.trim().isEmpty)) {
      continue;
    }
    if (ready.contains(product.categoryId) ||
        (drinksFirst && drinkIds.contains(product.categoryId))) {
      (groups[product.categoryId] ??= []).add(product);
    } else {
      preorder.add(product);
    }
  }
  final result = <Product>[];
  for (var row = 0; result.length < limit; row++) {
    final next = [
      for (final categoryId
          in drinksFirst
              ? drinkCategories.map((item) => item.category.id)
              : groups.keys)
        if (groups[categoryId] case final group? when row < group.length)
          group[row],
    ];
    if (next.isEmpty) break;
    result.addAll(next);
  }
  if (drinksFirst) return result.take(limit).toList();
  return [...result, ...preorder].take(limit).toList();
}
