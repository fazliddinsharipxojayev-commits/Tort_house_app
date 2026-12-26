import 'dart:async';

import '../models/bakery_models.dart';
import 'repository.dart';

/// Ilova ichidagi menyu nusxasi: internet bo‘lmaganda va testlarda ishlatiladi.
/// Mahsulotlarning filiallarga taqsimoti namunaviy, haqiqiysi admin paneldan keladi.
class MockRepository implements Repository {
  static const _ingredients = 'un, sariyog\', tuxum, qaymoq, shakar';
  static const _allergens = 'gluten, sut';

  @override
  Stream<void> watchCatalogChanges() => const Stream<void>.empty();

  static const branches = <Branch>[
    Branch(
      id: 'chortoq',
      name: 'Chortoq',
      address: 'Ishonch ko‘chasi, 16',
      phone: '+998998455651',
      mapUrl: 'https://maps.app.goo.gl/NsK8ekWAH299V2R39',
      latitude: 41.0727779,
      longitude: 71.8115019,
    ),
    Branch(
      id: 'uychi',
      name: 'Uychi',
      address: 'Mustaqillik shoh ko‘chasi',
      phone: '+998948880409',
      mapUrl: 'https://maps.app.goo.gl/cdfDrQ19kTt7cZpV7',
      latitude: 41.028814,
      longitude: 71.8495,
    ),
    Branch(
      id: 'yangiqorgon',
      name: 'Yangiqo‘rg‘on',
      address: 'Dehqon bozori yonida',
      phone: '+998933256454',
      mapUrl: 'https://maps.app.goo.gl/8Pniqq58dNEKRCySA',
      latitude: 41.1883775,
      longitude: 71.7277545,
    ),
    Branch(
      id: 'uchqorgon',
      name: 'Uchqo‘rg‘on',
      address: 'Uchqo‘rg‘on markazi',
      phone: '+998500955405',
      mapUrl: 'https://maps.app.goo.gl/gK5ZBj7h4kp8rFJG6',
      latitude: 41.11456,
      longitude: 72.0776281,
    ),
  ];

  static const categories = <Category>[
    Category(id: 'tort', name: 'Tortlar', imageKey: 'product_heart_cake'),
    Category(id: 'pir', name: 'Pirojniylar', imageKey: 'product_tart'),
    Category(id: 'sh', name: 'Shirinliklar', imageKey: 'product_cheesecake'),
    Category(id: 'pish', name: 'Pishiriqlar', imageKey: 'product_pastry'),
    Category(id: 'non', name: 'Non', imageKey: 'product_bread'),
    Category(
      id: 'ich',
      name: 'Kofe va ichimliklar',
      imageKey: 'product_coffee',
    ),
  ];

  static const products = <Product>[
    Product(
      id: 'p1',
      categoryId: 'tort',
      name: 'Yurakli tort "Mehr"',
      price: 189000,
      imageKey: 'product_heart_cake',
      description:
          'Vanilli biskvit, qaymoqli krem va qizil lenta bezagi. 1 kg, 8 porsiya.',
      tag: 'Bestseller',
      ingredients: _ingredients,
      allergens: _allergens,
      branchPrices: {
        'chortoq': null,
        'uychi': null,
        'yangiqorgon': null,
        'uchqorgon': null,
      },
    ),
    Product(
      id: 'p2',
      categoryId: 'sh',
      name: 'Cheesecake "Nyu-York"',
      price: 34000,
      imageKey: 'product_cheesecake',
      description: 'Klassik tvorogli cheesecake, qumli asos.',
      tag: 'Yangi',
      ingredients: _ingredients,
      allergens: _allergens,
      branchPrices: {'chortoq': null, 'uychi': null},
    ),
    Product(
      id: 'p3',
      categoryId: 'pir',
      name: 'Qulupnayli tartaletka',
      price: 18000,
      imageKey: 'product_tart',
      description: 'Qumli xamir, vanil krem, yangi qulupnay.',
      tag: 'Ommabop',
      ingredients: _ingredients,
      allergens: _allergens,
      branchPrices: {
        'chortoq': null,
        'uychi': null,
        'yangiqorgon': null,
        'uchqorgon': null,
      },
    ),
    Product(
      id: 'p4',
      categoryId: 'pish',
      name: 'Qatlamali pishiriq',
      price: 16000,
      imageKey: 'product_pastry',
      description: 'Sariyog\'li qatlamali xamir, issiq holda.',
      ingredients: _ingredients,
      allergens: _allergens,
      branchPrices: {
        'chortoq': null,
        'uychi': null,
        'yangiqorgon': null,
        'uchqorgon': null,
      },
    ),
    Product(
      id: 'p5',
      categoryId: 'ich',
      name: 'Kapuchino',
      price: 22000,
      imageKey: 'product_coffee',
      description: 'Ikki espresso, ipakdek sut ko\'pigi.',
      ingredients: 'espresso, sut',
      allergens: 'sut',
      branchPrices: {
        'chortoq': null,
        'uychi': null,
        'yangiqorgon': null,
        'uchqorgon': null,
      },
    ),
    Product(
      id: 'p6',
      categoryId: 'pir',
      name: 'Pirojniy "Medovik"',
      price: 29000,
      imageKey: 'product_cheesecake',
      description: 'Asalli qatlamli biskvit, smetanali krem.',
      tag: 'Ommabop',
      ingredients: _ingredients,
      allergens: _allergens,
      branchPrices: {
        'chortoq': null,
        'uychi': null,
        'yangiqorgon': null,
        'uchqorgon': null,
      },
    ),
    Product(
      id: 'p7',
      categoryId: 'tort',
      name: 'Tort "Napoleon"',
      price: 165000,
      imageKey: 'product_heart_cake',
      description: 'Qatlamli xamir va nozik vanil krem.',
      ingredients: _ingredients,
      allergens: _allergens,
      branchPrices: {'chortoq': null, 'yangiqorgon': null, 'uchqorgon': null},
    ),
    Product(
      id: 'p8',
      categoryId: 'non',
      name: 'Qo\'lda tayyorlangan non',
      price: 14000,
      imageKey: 'product_bread',
      description: 'Hamirturushli, qarsildoq po\'stloq.',
      ingredients: _ingredients,
      allergens: _allergens,
      branchPrices: {
        'chortoq': null,
        'uychi': null,
        'yangiqorgon': null,
        'uchqorgon': null,
      },
    ),
    Product(
      id: 'p9',
      categoryId: 'sh',
      name: 'Mini tartaletka',
      price: 9500,
      imageKey: 'product_tart',
      description: 'Shokoladli savat, rezavorlar.',
      ingredients: _ingredients,
      allergens: _allergens,
      branchPrices: {'chortoq': null, 'uychi': null},
    ),
    Product(
      id: 'p10',
      categoryId: 'ich',
      name: 'Latte',
      price: 24000,
      imageKey: 'product_coffee',
      description: 'Yumshoq sutli kofe.',
      ingredients: 'espresso, sut',
      allergens: 'sut',
      branchPrices: {'chortoq': null, 'uychi': null, 'yangiqorgon': null},
    ),
    Product(
      id: 'p11',
      categoryId: 'ich',
      name: 'Americano',
      price: 18000,
      imageKey: 'product_coffee',
      description: 'Klassik espresso va issiq suv.',
      ingredients: 'espresso, suv',
      allergens: '',
      branchPrices: {'chortoq': null, 'uychi': null},
    ),
    Product(
      id: 'p12',
      categoryId: 'ich',
      name: 'Flat white',
      price: 25000,
      imageKey: 'product_coffee',
      description: 'Kuchli espresso va baxmal sut.',
      ingredients: 'espresso, sut',
      allergens: 'sut',
      branchPrices: {'chortoq': null},
    ),
    Product(
      id: 'p13',
      categoryId: 'ich',
      name: 'Issiq shokolad',
      price: 26000,
      imageKey: 'product_coffee',
      description: 'Quyuq belgiya shokoladi.',
      ingredients: 'belgiya shokoladi, sut',
      allergens: 'sut',
      branchPrices: {'chortoq': null, 'yangiqorgon': null},
    ),
  ];

  static const banners = <HeroBanner>[
    HeroBanner(
      id: 'b1',
      imageKey: 'banner_1',
      title: 'Yangi yil shukuhiga mos tortlar',
      imagePositionY: 0.24,
    ),
    HeroBanner(
      id: 'b2',
      imageKey: 'banner_2',
      title: 'Yangicha uslubdagi shirinliklar',
      imagePositionY: 0.16,
    ),
    HeroBanner(
      id: 'b3',
      imageKey: 'banner_3',
      title: 'Har tishlamda bayram sehri',
      imagePositionY: -0.04,
    ),
    HeroBanner(
      id: 'b4',
      imageKey: 'banner_4',
      title: 'Sovg‘a qilishga arziydigan lazzat',
      imagePositionY: -0.10,
    ),
  ];

  static const promos = <Promo>[
    Promo(
      id: 'first-order',
      title: 'Birinchi buyurtmaga −15%',
      subtitle: 'Promokod: TORT15',
      code: 'TORT15',
      style: PromoStyle.burgundy,
      ctaLabel: 'Nusxalash',
      action: PromoAction.copyCode,
      discountPercent: 15,
      firstOrderOnly: true,
    ),
    Promo(
      id: 'invite',
      title: 'Do‘stingizni taklif qiling',
      subtitle: 'Ikkalangizga ham 20 000 so‘m sovg‘a',
      style: PromoStyle.gold,
      ctaLabel: 'Taklif qilish',
      action: PromoAction.invite,
    ),
    Promo(
      id: 'combo',
      title: 'Kofe + desert kombo',
      subtitle: 'Istalgan desert va kofe — 39 000 so‘m',
      style: PromoStyle.sand,
      ctaLabel: 'Ko‘rish',
      action: PromoAction.openCoffee,
    ),
  ];

  static const catalog = Catalog(
    branches: branches,
    categories: categories,
    products: products,
    banners: banners,
    promos: promos,
    settings: ShopSettings(cakeOrderCategoryIds: ['tort']),
  );

  final Map<String, BakeryOrder> _orders = {};

  @override
  Catalog get initialCatalog => catalog;

  @override
  Future<Catalog> getCatalog() async => catalog;

  /// Sinov uchun: buyurtma faqat xotirada turadi, hech qayerga yuborilmaydi.
  @override
  Future<BakeryOrder> createOrder(OrderDraft draft) async {
    final order = BakeryOrder(
      token: draft.token,
      number: 'TH-${1001 + _orders.length}',
      method: draft.method,
      branchId: draft.branch.id,
      payment: draft.payment,
      lines: draft.lines,
      total: draft.total,
      status: OrderStatus.created,
      createdAt: DateTime.now(),
      itemsTotal: draft.itemsTotal,
      deliveryFee: draft.deliveryFee,
      discount: draft.discount,
      promoCode: draft.promoCode,
      address: draft.address?.label,
      deliveryZone: draft.zone?.name ?? '',
      latitude: draft.address?.latitude,
      longitude: draft.address?.longitude,
      wantedDate: DateTime.tryParse(draft.wantedDate),
      wantedTime: draft.wantedTime,
      comment: draft.comment,
    );
    return _orders.putIfAbsent(draft.token, () => order);
  }

  @override
  Future<List<BakeryOrder>> getOrders(List<String> tokens) async => [
    for (final token in tokens) ?_orders[token],
  ];

  @override
  Future<BakeryOrder> cancelOrder(String token) async {
    final order = _orders[token];
    if (order == null || order.status != OrderStatus.created) {
      throw const OrderFailure('CANNOT_CANCEL');
    }
    return _orders[token] = BakeryOrder.fromJson({
      ...order.toJson(),
      'status': OrderStatus.cancelled.code,
    });
  }
}
