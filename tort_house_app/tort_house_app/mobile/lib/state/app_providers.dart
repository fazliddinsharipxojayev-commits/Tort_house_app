import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local_store.dart';
import '../data/models/bakery_models.dart';
import '../data/repositories/mock_repository.dart';
import '../data/repositories/repository.dart';

// ---------------------------------------------------------------- manbalar

/// `main()` da API bilan almashtiriladi. Testlar mock bilan ishlaydi.
final repositoryProvider = Provider<Repository>((ref) => MockRepository());

final localStoreProvider = Provider<LocalStore>((ref) => MemoryStore());

// ------------------------------------------------------------------ katalog

class CatalogState {
  const CatalogState(
    this.catalog, {
    this.refreshing = false,
    this.failed = false,
    this.fresh = false,
  });

  final Catalog catalog;
  final bool refreshing;

  /// Oxirgi yangilash o‘xshamadi: ekranda saqlangan nusxa turibdi.
  final bool failed;

  /// Bazadan shu safar olingan. Telefondagi nusxaning qoldig‘iga ishonilmaydi.
  final bool fresh;
}

final catalogProvider = NotifierProvider<CatalogController, CatalogState>(
  CatalogController.new,
);

class CatalogController extends Notifier<CatalogState> {
  DateTime? _loadedAt;
  Future<void>? _running;
  StreamSubscription<void>? _events;
  Timer? _fallbackRefresh;
  bool _refreshQueued = false;

  @override
  CatalogState build() {
    final repository = ref.watch(repositoryProvider);
    final initial = repository.initialCatalog;
    _events = repository.watchCatalogChanges().listen(
      (_) => unawaited(refresh()),
      onError: (_) {},
    );
    _fallbackRefresh = Timer.periodic(
      const Duration(seconds: 45),
      (_) => unawaited(refresh()),
    );
    ref.onDispose(() {
      unawaited(_events?.cancel());
      _fallbackRefresh?.cancel();
    });
    scheduleMicrotask(() {
      if (ref.mounted) unawaited(refresh());
    });
    return CatalogState(initial, refreshing: true);
  }

  Future<void> refresh() {
    final running = _running;
    if (running != null) {
      _refreshQueued = true;
      return running;
    }
    final next = _load().whenComplete(() {
      _running = null;
      if (_refreshQueued && ref.mounted) {
        _refreshQueued = false;
        unawaited(refresh());
      }
    });
    _running = next;
    return next;
  }

  /// Ilovadagi katalog eskirgan bo‘lsa (50 soniyadan eski) backend’dan qayta olinadi.
  void refreshIfStale() {
    final loadedAt = _loadedAt;
    if (loadedAt == null ||
        DateTime.now().difference(loadedAt) > const Duration(seconds: 50)) {
      unawaited(refresh());
    }
  }

  Future<void> _load() async {
    state = CatalogState(
      state.catalog,
      refreshing: true,
      failed: state.failed,
      fresh: state.fresh,
    );
    try {
      final catalog = await ref.read(repositoryProvider).getCatalog();
      if (!ref.mounted) return;
      _loadedAt = DateTime.now();
      state = CatalogState(catalog, fresh: true);
    } catch (_) {
      if (ref.mounted) state = CatalogState(state.catalog, failed: true);
    }
  }
}

final branchesProvider = Provider<List<Branch>>(
  (ref) => ref.watch(catalogProvider.select((s) => s.catalog.branches)),
);
final categoriesProvider = Provider<List<Category>>(
  (ref) => ref.watch(catalogProvider.select((s) => s.catalog.categories)),
);
final bannersProvider = Provider<List<HeroBanner>>(
  (ref) => ref.watch(catalogProvider.select((s) => s.catalog.banners)),
);
final promosProvider = Provider<List<Promo>>(
  (ref) => ref.watch(catalogProvider.select((s) => s.catalog.promos)),
);
final settingsProvider = Provider<ShopSettings>(
  (ref) => ref.watch(catalogProvider.select((s) => s.catalog.settings)),
);

/// Hamma mahsulot, tanlangan filial narxi va qoldig‘i bilan.
final allProductsProvider = Provider<Map<String, Product>>((ref) {
  final products = ref.watch(catalogProvider.select((s) => s.catalog.products));
  final fresh = ref.watch(catalogProvider.select((s) => s.fresh));
  final branchId = ref.watch(branchProvider.select((branch) => branch?.id));
  return {
    for (final product in products)
      product.id: product.forBranch(branchId, stockKnown: fresh),
  };
});

/// Menyu va qidiruvda filial qoldig‘idan qat’i nazar barcha katalog mahsulotlari ko‘rsatiladi.
final browseProductsProvider = Provider<List<Product>>(
  (ref) => ref.watch(allProductsProvider).values.toList(),
);

/// Admin katalogidagi barcha faol kategoriyalar ko‘rsatiladi.
final browseCategoriesProvider = Provider<List<Category>>(
  (ref) => ref.watch(categoriesProvider),
);

/// Faqat tanlangan filialda bor mahsulotlar. Filial tanlanmagan bo‘lsa, hammasi.
final productsProvider = Provider<List<Product>>((ref) {
  final branchId = ref.watch(branchProvider.select((branch) => branch?.id));
  return [
    for (final product in ref.watch(allProductsProvider).values)
      if (product.availableIn(branchId)) product,
  ];
});

/// Tanlangan filialda kamida bitta mahsuloti bor kategoriyalar.
final visibleCategoriesProvider = Provider<List<Category>>((ref) {
  final used = {
    for (final product in ref.watch(productsProvider)) product.categoryId,
  };
  return [
    for (final category in ref.watch(categoriesProvider))
      if (used.contains(category.id)) category,
  ];
});

// ------------------------------------------------------------------- filial

final branchProvider = NotifierProvider<BranchController, Branch?>(
  BranchController.new,
);

class BranchController extends Notifier<Branch?> {
  static const _key = 'branch';
  String? _id;

  @override
  Branch? build() {
    _id ??= ref.watch(localStoreProvider).read(_key);
    return ref
        .watch(branchesProvider)
        .where((branch) => branch.id == _id)
        .firstOrNull;
  }

  void select(Branch branch) {
    _id = branch.id;
    ref.read(localStoreProvider).write(_key, branch.id);
    state = branch;
  }
}

// ------------------------------------------------------------------- savat

final cartProvider = NotifierProvider<CartController, Map<String, int>>(
  CartController.new,
);

class CartController extends Notifier<Map<String, int>> {
  static const _key = 'cart';
  static const maxPerItem = 99;

  @override
  Map<String, int> build() {
    final products = ref.watch(allProductsProvider);
    final stored = ref
        .watch(localStoreProvider)
        .readJson<Map<String, int>>(
          _key,
          (json) => {
            for (final entry in (json! as Map).entries)
              if (entry.value is int && (entry.value as int) > 0)
                '${entry.key}': entry.value as int,
          },
        );
    if (stored == null) return const {};
    return {
      for (final entry in stored.entries)
        if (min(entry.value, products[entry.key]?.stock ?? maxPerItem) > 0)
          entry.key: min(entry.value, products[entry.key]?.stock ?? maxPerItem),
    };
  }

  void _set(Map<String, int> next) {
    state = Map.unmodifiable(next);
    ref.read(localStoreProvider).writeJson(_key, next.isEmpty ? null : next);
  }

  void add(String productId, [int quantity = 1]) {
    if (quantity <= 0) return;
    final maxQuantity =
        ref.read(allProductsProvider)[productId]?.stock ?? maxPerItem;
    final nextQuantity = min((state[productId] ?? 0) + quantity, maxQuantity);
    if (nextQuantity <= 0) return;
    _set({...state, productId: nextQuantity});
  }

  void remove(String productId) {
    final next = Map<String, int>.of(state);
    final quantity = (next[productId] ?? 0) - 1;
    if (quantity <= 0) {
      next.remove(productId);
    } else {
      next[productId] = quantity;
    }
    _set(next);
  }

  void removeLine(String productId) =>
      _set(Map<String, int>.of(state)..remove(productId));

  void replace(Map<String, int> lines) => _set(Map<String, int>.of(lines));

  void clear() => _set(const {});
}

class CartLine {
  const CartLine(this.product, this.quantity, {required this.available});

  final Product product;
  final int quantity;

  /// Filialda tugagan bo‘lsa `false`: buyurtmaga kirmaydi.
  final bool available;

  int get total => product.price * quantity;
}

class CartSummary {
  const CartSummary(this.lines);

  final List<CartLine> lines;

  Iterable<CartLine> get orderable => lines.where((line) => line.available);
  Iterable<CartLine> get missing => lines.where((line) => !line.available);
  int get itemsTotal => orderable.fold(0, (sum, line) => sum + line.total);
  int get count => orderable.fold(0, (sum, line) => sum + line.quantity);
  bool get isEmpty => orderable.isEmpty;
}

final cartSummaryProvider = Provider<CartSummary>((ref) {
  final products = ref.watch(allProductsProvider);
  final branchId = ref.watch(branchProvider.select((branch) => branch?.id));
  return CartSummary([
    for (final entry in ref.watch(cartProvider).entries)
      if (products[entry.key] case final product?)
        CartLine(
          product,
          entry.value,
          available: product.availableIn(branchId),
        ),
  ]);
});

final cartItemCountProvider = Provider<int>(
  (ref) => ref.watch(cartSummaryProvider.select((cart) => cart.count)),
);

// -------------------------------------------------------- mijoz va manzillar

final customerProvider = NotifierProvider<CustomerController, Customer?>(
  CustomerController.new,
);

class CustomerController extends Notifier<Customer?> {
  static const _key = 'customer';

  @override
  Customer? build() => ref
      .watch(localStoreProvider)
      .readJson<Customer>(
        _key,
        (json) => Customer.fromJson((json! as Map).cast<String, dynamic>()),
      );

  void save(Customer customer) {
    state = customer;
    ref.read(localStoreProvider).writeJson(_key, customer.toJson());
  }

  void signOut() {
    state = null;
    ref.read(localStoreProvider).write(_key, null);
  }
}

/// Tanlangan manzillar: birinchisi hozirgi tanlangani.
final addressesProvider =
    NotifierProvider<AddressController, List<DeliveryAddress>>(
      AddressController.new,
    );

final deliveryAddressProvider = Provider<DeliveryAddress?>(
  (ref) => ref.watch(addressesProvider).firstOrNull,
);

class AddressController extends Notifier<List<DeliveryAddress>> {
  static const _key = 'addresses';
  static const _limit = 6;

  @override
  List<DeliveryAddress> build() =>
      ref
          .watch(localStoreProvider)
          .readJson<List<DeliveryAddress>>(
            _key,
            (json) => [
              for (final item in json! as List)
                DeliveryAddress.fromJson((item as Map).cast<String, dynamic>()),
            ],
          ) ??
      const [];

  void _set(List<DeliveryAddress> next) {
    state = List.unmodifiable(next);
    ref.read(localStoreProvider).writeJson(_key, [
      for (final address in next) address.toJson(),
    ]);
  }

  void select(DeliveryAddress address) => _set(
    [
      address,
      ...state.where((saved) => !saved.isNear(address)),
    ].take(_limit).toList(),
  );

  void remove(DeliveryAddress address) =>
      _set(state.where((saved) => !identical(saved, address)).toList());
}

final favouritesProvider = NotifierProvider<FavouritesController, Set<String>>(
  FavouritesController.new,
);

class FavouritesController extends Notifier<Set<String>> {
  static const _key = 'favourites';

  @override
  Set<String> build() =>
      ref
          .watch(localStoreProvider)
          .readJson<Set<String>>(
            _key,
            (json) => {for (final id in json! as List) '$id'},
          ) ??
      const {};

  /// Qo‘shilgan bo‘lsa `true`.
  bool toggle(String productId) {
    final next = {...state};
    final added = next.add(productId);
    if (!added) next.remove(productId);
    state = Set.unmodifiable(next);
    ref.read(localStoreProvider).writeJson(_key, next.toList());
    return added;
  }
}

/// Ko‘rilgan aksiyalar: qo‘ng‘iroqchadagi raqam faqat yangilarini sanaydi.
final seenPromosProvider = NotifierProvider<SeenPromosController, Set<String>>(
  SeenPromosController.new,
);

class SeenPromosController extends Notifier<Set<String>> {
  static const _key = 'seen_promos';

  @override
  Set<String> build() =>
      ref
          .watch(localStoreProvider)
          .readJson<Set<String>>(
            _key,
            (json) => {for (final id in json! as List) '$id'},
          ) ??
      const {};

  void markAll(Iterable<String> ids) {
    if (state.containsAll(ids)) return;
    state = {...state, ...ids};
    ref.read(localStoreProvider).writeJson(_key, state.toList());
  }
}

final unseenPromoCountProvider = Provider<int>((ref) {
  final seen = ref.watch(seenPromosProvider);
  return ref
      .watch(promosProvider)
      .where((promo) => !seen.contains(promo.id))
      .length;
});

// --------------------------------------------------------------- buyurtmalar

final orderMethodProvider =
    NotifierProvider<OrderMethodController, OrderMethod>(
      OrderMethodController.new,
    );

class OrderMethodController extends Notifier<OrderMethod> {
  static const _key = 'method';

  @override
  OrderMethod build() =>
      OrderMethod.parse(ref.watch(localStoreProvider).read(_key));

  void setMethod(OrderMethod method) {
    state = method;
    ref.read(localStoreProvider).write(_key, method.name);
  }
}

final ordersProvider = NotifierProvider<OrdersController, List<BakeryOrder>>(
  OrdersController.new,
);

class OrdersController extends Notifier<List<BakeryOrder>> {
  static const _key = 'orders';
  static const _limit = 50;

  @override
  List<BakeryOrder> build() =>
      ref
          .watch(localStoreProvider)
          .readJson<List<BakeryOrder>>(
            _key,
            (json) => [
              for (final item in json! as List)
                BakeryOrder.fromJson((item as Map).cast<String, dynamic>()),
            ],
          ) ??
      const [];

  void _set(List<BakeryOrder> next) {
    state = List.unmodifiable(next.take(_limit));
    ref.read(localStoreProvider).writeJson(_key, [
      for (final order in state) order.toJson(),
    ]);
  }

  /// Javob kelmay qolgan buyurtma kaliti: internet qaytgach, u bazaga
  /// tushgan-tushmagani shu kalit bilan tekshiriladi.
  static const _pendingKey = 'pending_order';

  Future<BakeryOrder> submit(OrderDraft draft) async {
    final store = ref.read(localStoreProvider)..write(_pendingKey, draft.token);
    try {
      final order = await ref.read(repositoryProvider).createOrder(draft);
      store.write(_pendingKey, null);
      _add(order);
      return order;
    } on OrderFailure catch (failure) {
      if (failure.code != OrderFailure.offline.code) {
        store.write(_pendingKey, null);
      }
      rethrow;
    }
  }

  /// Avval yuborilgan, lekin javobi kelmagan buyurtma bazada bormi?
  Future<BakeryOrder?> recover(String token) async {
    final found = await ref.read(repositoryProvider).getOrders([token]);
    if (found.isEmpty) return null;
    ref.read(localStoreProvider).write(_pendingKey, null);
    _add(found.first);
    return found.first;
  }

  void _add(BakeryOrder order) =>
      _set([order, ...state.where((saved) => saved.token != order.token)]);

  Future<void> cancel(String token) async {
    final order = await ref.read(repositoryProvider).cancelOrder(token);
    _replace([order]);
  }

  /// Holatlarni bazadan yangilaydi. Internet bo‘lmasa `false`.
  Future<bool> refresh() async {
    final open = [
      for (final order in state)
        if (!order.status.isFinal) order.token,
    ];
    try {
      final pending = ref.read(localStoreProvider).read(_pendingKey);
      if (pending != null) await recover(pending);
      if (open.isEmpty) return true;
      final fresh = await ref.read(repositoryProvider).getOrders(open);
      if (ref.mounted) _replace(fresh);
      return true;
    } catch (_) {
      return false;
    }
  }

  void _replace(List<BakeryOrder> fresh) {
    final byToken = {for (final order in fresh) order.token: order};
    _set([for (final order in state) byToken[order.token] ?? order]);
  }
}

final activeOrdersProvider = Provider<List<BakeryOrder>>(
  (ref) => [
    for (final order in ref.watch(ordersProvider))
      if (!order.status.isFinal) order,
  ],
);

/// Bonus: topshirilgan buyurtmalar summasining admin belgilagan foizi.
final bonusBalanceProvider = Provider<int>((ref) {
  final percent = ref.watch(settingsProvider).bonusPercent;
  return ref
      .watch(ordersProvider)
      .where((order) => order.status == OrderStatus.delivered)
      .fold(
        0,
        (sum, order) =>
            sum + (order.itemsTotal - order.discount) * percent ~/ 100,
      );
});

// ------------------------------------------------------------ ekran holatlari

final selectedCategoryProvider =
    NotifierProvider<ValueController<String>, String>(
      () => ValueController('all'),
    );

final searchQueryProvider = NotifierProvider<ValueController<String>, String>(
  () => ValueController(''),
);

final paymentMethodProvider = NotifierProvider<ValueController<String>, String>(
  () => ValueController('Naqd'),
);

/// Aksiyadan nusxalangan promokod: rasmiylashtirishda o‘zi qo‘yiladi.
final promoCodeProvider = NotifierProvider<ValueController<String?>, String?>(
  () => ValueController(null),
);

class ValueController<T> extends Notifier<T> {
  ValueController(this.initialValue);

  final T initialValue;

  @override
  T build() => initialValue;

  void set(T value) => state = value;
}

/// Tasodifiy UUID v4: buyurtmaning maxfiy kaliti.
String newToken() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = [
    for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0'),
  ].join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
