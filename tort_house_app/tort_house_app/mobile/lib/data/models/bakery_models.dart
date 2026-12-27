import 'dart:math' as math;

enum OrderMethod {
  delivery,
  pickup;

  static OrderMethod parse(Object? value) =>
      value == 'pickup' ? OrderMethod.pickup : OrderMethod.delivery;

  String get label =>
      this == OrderMethod.delivery ? 'Yetkazib berish' : 'Olib ketish';
}

double? _double(Object? value) => value is num ? value.toDouble() : null;
int _int(Object? value, [int fallback = 0]) =>
    value is num ? value.toInt() : fallback;
String _string(Object? value) => value is String ? value : '';
List<Map<String, dynamic>> _maps(Object? value) => value is List
    ? [
        for (final item in value)
          if (item is Map) item.cast<String, dynamic>(),
      ]
    : const [];

/// Ikki nuqta orasidagi masofa (km), to‘g‘ri chiziq bo‘yicha.
double distanceKm(double lat1, double lon1, double lat2, double lon2) {
  double rad(double degrees) => degrees * math.pi / 180;
  final a =
      math.pow(math.sin(rad(lat2 - lat1) / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(rad(lon2 - lon1) / 2), 2);
  return 6371 * 2 * math.asin(math.min(1, math.sqrt(a)));
}

/// Yetkazib beriladigan joy (mahalla, qishloq) va uning narxi.
class DeliveryZone {
  const DeliveryZone({required this.id, required this.name, required this.fee});

  factory DeliveryZone.fromJson(Map<String, dynamic> json) => DeliveryZone(
    id: _string(json['id']),
    name: _string(json['name']),
    fee: math.max(0, _int(json['fee'])),
  );

  final String id;
  final String name;
  final int fee;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'fee': fee};
}

class Branch {
  const Branch({
    required this.id,
    required this.name,
    this.address = '',
    this.phone = '',
    this.mapUrl = '',
    this.latitude,
    this.longitude,
    this.opensAt = '08:00',
    this.closesAt = '00:00',
    this.deliveryEnabled = true,
    this.deliveryZones = const [],
  });

  factory Branch.fromJson(Map<String, dynamic> json) => Branch(
    id: _string(json['id']),
    name: _string(json['name']),
    address: _string(json['address']),
    phone: _string(json['phone']),
    mapUrl: _string(json['map_url']),
    latitude: _double(json['latitude']),
    longitude: _double(json['longitude']),
    opensAt: json['opens_at'] is String ? json['opens_at'] as String : '08:00',
    closesAt: json['closes_at'] is String
        ? json['closes_at'] as String
        : '00:00',
    deliveryEnabled: json['delivery_enabled'] != false,
    deliveryZones: _maps(
      json['delivery_zones'],
    ).map(DeliveryZone.fromJson).toList(),
  );

  final String id;
  final String name;
  final String address;
  final String phone;
  final String mapUrl;
  final double? latitude;
  final double? longitude;
  final String opensAt;
  final String closesAt;
  final bool deliveryEnabled;

  /// Bo‘sh bo‘lsa, hamma joyga «Sozlamalar»dagi bitta narx.
  final List<DeliveryZone> deliveryZones;

  bool get hasZones => deliveryZones.isNotEmpty;

  DeliveryZone? zone(String? id) =>
      deliveryZones.where((item) => item.id == id).firstOrNull;

  String get label => '$name filial';

  String get hours => openMinutes == 0 && closeMinutes == 24 * 60
      ? 'Kecha-kunduz'
      : '$opensAt dan $closesAt gacha';

  bool get hasLocation => latitude != null && longitude != null;

  static int _minutes(String time) {
    final parts = time.split(':');
    if (parts.length < 2) return 0;
    return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
  }

  int get openMinutes => _minutes(opensAt);

  /// Yopilish «00:00» bo‘lsa, kun oxiri degani.
  int get closeMinutes {
    final close = _minutes(closesAt);
    return close <= openMinutes ? 24 * 60 : close;
  }

  bool isOpenAt(DateTime tashkentTime) {
    final minutes = tashkentTime.hour * 60 + tashkentTime.minute;
    return minutes >= openMinutes && minutes < closeMinutes;
  }

  double? distanceTo(double lat, double lon) =>
      hasLocation ? distanceKm(latitude!, longitude!, lat, lon) : null;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'address': address,
    'phone': phone,
    'map_url': mapUrl,
    'latitude': latitude,
    'longitude': longitude,
    'opens_at': opensAt,
    'closes_at': closesAt,
    'delivery_enabled': deliveryEnabled,
    'delivery_zones': [for (final zone in deliveryZones) zone.toJson()],
  };
}

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.imageKey,
    this.leadDays = 0,
  });

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: _string(json['id']),
    name: _string(json['name']),
    imageKey: _string(json['image_key']),
    leadDays: _int(json['lead_days']),
  );

  final String id;
  final String name;

  /// `assets/images/` ichidagi nom, to‘liq asset yo‘li yoki internet manzili.
  final String imageKey;

  /// Shu kategoriya kamida necha kun oldin buyurtma qilinadi.
  final int leadDays;
}

class Product {
  const Product({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.price,
    required this.imageKey,
    required this.description,
    this.tag,
    this.allergens = '',
    this.ingredients = '',
    this.branchPrices,
    this.branchStock = const {},
    this.stock,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: _string(json['id']),
    categoryId: _string(json['category_id']),
    name: _string(json['name']),
    price: _int(json['price']),
    imageKey: _string(json['image_url']),
    description: _string(json['description']),
    tag: _string(json['tag']).trim().isEmpty ? null : _string(json['tag']),
    allergens: _string(json['allergens']),
    ingredients: _string(json['ingredients']),
    branchPrices: json['branches'] == null
        ? null
        : {
            for (final row in _maps(json['branches']))
              _string(row['id']): row['price'] is num
                  ? _int(row['price'])
                  : null,
          },
    branchStock: {
      for (final row in _maps(json['branches']))
        if (row['quantity'] is num) _string(row['id']): _int(row['quantity']),
    },
  );

  final String id;
  final String categoryId;
  final String name;
  final int price;
  final String imageKey;
  final String description;
  final String? tag;
  final String allergens;
  final String ingredients;

  /// Mahsulot bor filiallar. Qiymat: shu filialdagi alohida narx yoki `null`.
  /// Xaritaning o‘zi `null` bo‘lsa, mahsulot hamma filialda bor.
  final Map<String, int?>? branchPrices;

  /// Kassadagi qoldiq: filial → dona. Sanalmaydigan mahsulotda filial yo‘q.
  final Map<String, int> branchStock;

  /// Tanlangan filialdagi qoldiq. `null`: noma’lum.
  final int? stock;

  bool availableIn(String? branchId) =>
      branchId == null ||
      branchPrices == null ||
      branchPrices!.containsKey(branchId);

  /// Tanlangan filialdagi narxi va qoldig‘i bilan nusxasi. Menyu eskirgan
  /// bo‘lsa ([stockKnown] = false), eski sonlar ko‘rsatilmaydi.
  Product forBranch(String? branchId, {bool stockKnown = true}) {
    final stocks = stockKnown ? branchStock : const <String, int>{};
    return Product(
      id: id,
      categoryId: categoryId,
      name: name,
      price: branchPrices?[branchId] ?? price,
      imageKey: imageKey,
      description: description,
      tag: tag,
      allergens: allergens,
      ingredients: ingredients,
      branchPrices: branchPrices,
      branchStock: stocks,
      stock: stocks[branchId],
    );
  }
}

class HeroBanner {
  const HeroBanner({
    required this.id,
    required this.imageKey,
    required this.title,
    required this.imagePositionY,
  });

  factory HeroBanner.fromJson(Map<String, dynamic> json) => HeroBanner(
    id: _string(json['id']),
    imageKey: _string(json['image_url']),
    title: _string(json['title']),
    imagePositionY: _double(json['focus_y']) ?? 0,
  );

  final String id;
  final String imageKey;
  final String title;
  final double imagePositionY;
}

enum PromoStyle {
  burgundy,
  gold,
  sand;

  static PromoStyle parse(Object? value) => switch (value) {
    'gold' => PromoStyle.gold,
    'sand' => PromoStyle.sand,
    _ => PromoStyle.burgundy,
  };
}

enum PromoAction {
  copyCode,
  invite,
  openCoffee,
  openMenu;

  static PromoAction parse(Object? value) => switch (value) {
    'copy_code' => PromoAction.copyCode,
    'invite' => PromoAction.invite,
    'open_coffee' => PromoAction.openCoffee,
    _ => PromoAction.openMenu,
  };
}

class Promo {
  const Promo({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.style,
    required this.ctaLabel,
    required this.action,
    this.code,
    this.discountPercent = 0,
    this.firstOrderOnly = false,
  });

  factory Promo.fromJson(Map<String, dynamic> json) => Promo(
    id: _string(json['id']),
    title: _string(json['title']),
    subtitle: _string(json['subtitle']),
    style: PromoStyle.parse(json['style']),
    ctaLabel: _string(json['cta_label']),
    action: PromoAction.parse(json['cta_action']),
    code: _string(json['code']).trim().isEmpty ? null : _string(json['code']),
    discountPercent: _int(json['discount_percent']),
    firstOrderOnly: json['first_order_only'] == true,
  );

  final String id;
  final String title;
  final String subtitle;
  final PromoStyle style;
  final String ctaLabel;
  final PromoAction action;
  final String? code;
  final int discountPercent;
  final bool firstOrderOnly;
}

class ProductRecommendationRule {
  const ProductRecommendationRule({
    this.primaryCategoryIds = const [],
    this.recommendedCategoryIds = const [],
  });

  factory ProductRecommendationRule.fromJson(Map<String, dynamic> json) =>
      ProductRecommendationRule(
        primaryCategoryIds: _strings(json['primary_category_ids']),
        recommendedCategoryIds: _strings(json['recommended_category_ids']),
      );

  final List<String> primaryCategoryIds;
  final List<String> recommendedCategoryIds;
}

List<String> _strings(Object? value) => value is List
    ? value.whereType<String>().where((item) => item.isNotEmpty).toList()
    : const [];

/// Admin paneldagi «Sozlamalar». Yo‘q yoki noto‘g‘ri qiymat o‘rniga standart olinadi.
class ShopSettings {
  const ShopSettings({
    this.deliveryFee = 15000,
    this.deliveryRadiusKm = 0,
    this.deliveryLocations = const [],
    this.ordersEnabled = true,
    this.cakeOrdersEnabled = true,
    this.cakeOrderCategoryIds = const [],
    this.productRecommendations = const [],
    this.bonusPercent = 3,
    this.telegram = 'tort_house_chartak',
    this.complaints = 'taklif_shikoyatlarbot',
    this.instagram = 'tort_house_uz',
    this.customCakeNote = 'Zakaz tortlar 24 soatdan keyin tayyor bo‘ladi',
    this.mapTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    this.mapAttribution = '© OpenStreetMap',
  });

  factory ShopSettings.fromJson(Map<String, dynamic> json) {
    const base = ShopSettings();
    String text(String key, String fallback) {
      final value = _string(json[key]).trim();
      return value.isEmpty ? fallback : value;
    }

    String username(String key, String fallback) => text(key, fallback)
        .replaceFirst(RegExp(r'^(https?://)?(www\.)?[a-z.]+/'), '')
        .replaceAll('@', '')
        .replaceAll('/', '');

    int number(String key, int fallback) {
      final value = json[key];
      if (value is num) return value.toInt();
      return value is String ? int.tryParse(value) ?? fallback : fallback;
    }

    final tiles = text('map_tile_url', base.mapTileUrl);
    return ShopSettings(
      deliveryFee: math.max(0, number('delivery_fee', base.deliveryFee)),
      deliveryRadiusKm: math.max(
        0,
        number('delivery_radius_km', base.deliveryRadiusKm),
      ),
      deliveryLocations: _maps(json['delivery_locations'])
          .map(DeliveryZone.fromJson)
          .where((zone) => zone.id.isNotEmpty && zone.name.isNotEmpty)
          .toList(),
      ordersEnabled: json['orders_enabled'] != false,
      cakeOrdersEnabled: json['cake_orders_enabled'] != false,
      cakeOrderCategoryIds: _strings(json['cake_order_category_ids']),
      productRecommendations: _maps(
        json['product_recommendations'],
      ).map(ProductRecommendationRule.fromJson).toList(),
      bonusPercent: number('bonus_percent', base.bonusPercent).clamp(0, 100),
      telegram: username('telegram_username', base.telegram),
      complaints: username('complaints_username', base.complaints),
      instagram: username('instagram_username', base.instagram),
      customCakeNote: text('custom_cake_note', base.customCakeNote),
      mapTileUrl: tiles.startsWith('https://') && tiles.contains('{z}')
          ? tiles
          : base.mapTileUrl,
      mapAttribution: text('map_attribution', base.mapAttribution),
    );
  }

  final int deliveryFee;

  /// 0 bo‘lsa, masofa cheklanmagan.
  final int deliveryRadiusKm;
  final List<DeliveryZone> deliveryLocations;
  final bool ordersEnabled;
  final bool cakeOrdersEnabled;
  final List<String> cakeOrderCategoryIds;
  final List<ProductRecommendationRule> productRecommendations;
  final int bonusPercent;
  final String telegram;
  final String complaints;
  final String instagram;
  final String customCakeNote;
  final String mapTileUrl;
  final String mapAttribution;
}

/// Ilovaga kerak bo‘lgan hamma ma’lumot: bitta so‘rovda keladi.
class Catalog {
  const Catalog({
    required this.branches,
    required this.categories,
    required this.products,
    required this.banners,
    required this.promos,
    this.settings = const ShopSettings(),
  });

  factory Catalog.fromJson(Map<String, dynamic> json) => Catalog(
    branches: _maps(json['branches']).map(Branch.fromJson).toList(),
    categories: _maps(json['categories']).map(Category.fromJson).toList(),
    products: _maps(json['products']).map(Product.fromJson).toList(),
    banners: _maps(json['banners']).map(HeroBanner.fromJson).toList(),
    promos: _maps(json['promos']).map(Promo.fromJson).toList(),
    settings: ShopSettings.fromJson(
      json['settings'] is Map
          ? (json['settings'] as Map).cast<String, dynamic>()
          : const {},
    ),
  );

  final List<Branch> branches;
  final List<Category> categories;
  final List<Product> products;
  final List<HeroBanner> banners;
  final List<Promo> promos;
  final ShopSettings settings;
}

/// Kartadan tanlangan yetkazib berish nuqtasi.
class DeliveryAddress {
  const DeliveryAddress({
    required this.latitude,
    required this.longitude,
    required this.label,
    this.note = '',
    this.zoneId,
  });

  factory DeliveryAddress.fromJson(Map<String, dynamic> json) =>
      DeliveryAddress(
        latitude: _double(json['latitude']) ?? 0,
        longitude: _double(json['longitude']) ?? 0,
        label: _string(json['label']),
        note: _string(json['note']),
        zoneId: json['zone_id'] is String ? json['zone_id'] as String : null,
      );

  final double latitude;
  final double longitude;
  final String label;

  /// Kuryer uchun ixtiyoriy izoh (podyezd, mo‘ljal).
  final String note;

  /// Filial ro‘yxatidagi joy: yetkazish narxi shundan olinadi.
  final String? zoneId;

  DeliveryAddress withZone(String id) => DeliveryAddress(
    latitude: latitude,
    longitude: longitude,
    label: label,
    note: note,
    zoneId: id,
  );

  /// Taxminan bitta uy (~30 m) ichidagi nuqtalar bitta manzil hisoblanadi.
  bool isNear(DeliveryAddress other) =>
      distanceKm(latitude, longitude, other.latitude, other.longitude) < 0.03;

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'label': label,
    'note': note,
    'zone_id': zoneId,
  };
}

class Customer {
  const Customer({required this.name, required this.phone});

  factory Customer.fromJson(Map<String, dynamic> json) =>
      Customer(name: _string(json['name']), phone: _string(json['phone']));

  final String name;

  /// «+998901234567» ko‘rinishida.
  final String phone;

  Map<String, dynamic> toJson() => {'name': name, 'phone': phone};
}

class OrderLine {
  const OrderLine({
    required this.productId,
    required this.quantity,
    this.name = '',
    this.price = 0,
  });

  factory OrderLine.fromJson(Map<String, dynamic> json) => OrderLine(
    productId: _string(json['product_id']),
    quantity: _int(json['quantity'], 1),
    name: _string(json['name']),
    price: _int(json['price']),
  );

  final String productId;
  final int quantity;
  final String name;
  final int price;

  int get total => price * quantity;

  Map<String, dynamic> toJson() => {
    'product_id': productId,
    'quantity': quantity,
    'name': name,
    'price': price,
  };
}

enum OrderStatus {
  created('new', 'Yuborildi, filial javobini kutyapti'),
  accepted('accepted', 'Qabul qilindi'),
  preparing('preparing', 'Tayyorlanmoqda'),
  ready('ready', 'Tayyor, olib ketishingiz mumkin'),
  courier('courier_on_the_way', 'Kuryer yo‘lda'),
  delivered('delivered', 'Topshirildi'),
  cancelled('cancelled', 'Bekor qilindi');

  const OrderStatus(this.code, this.label);

  final String code;
  final String label;

  bool get isFinal => this == delivered || this == cancelled;

  static OrderStatus parse(Object? value) => OrderStatus.values.firstWhere(
    (status) => status.code == value,
    orElse: () => OrderStatus.created,
  );

  /// Buyurtma turi bo‘yicha bosqichlar.
  static List<OrderStatus> steps(OrderMethod method) => [
    created,
    accepted,
    preparing,
    if (method == OrderMethod.delivery) courier else ready,
    delivered,
  ];
}

/// Savatdan baza yoki Telegramga yuboriladigan buyurtma.
class OrderDraft {
  const OrderDraft({
    required this.token,
    required this.method,
    required this.branch,
    required this.customer,
    required this.payment,
    required this.lines,
    required this.itemsTotal,
    required this.deliveryFee,
    required this.discount,
    required this.wantedDate,
    this.wantedTime,
    this.address,
    this.zone,
    this.comment = '',
    this.promoCode,
  });

  /// Buyurtmaning maxfiy kaliti: takror yuborilsa ham bitta buyurtma bo‘ladi.
  final String token;
  final OrderMethod method;
  final Branch branch;
  final Customer customer;
  final String payment;
  final List<OrderLine> lines;
  final int itemsTotal;
  final int deliveryFee;
  final int discount;

  /// `yyyy-mm-dd`
  final String wantedDate;

  /// `HH:MM` yoki `null` (imkon qadar tez).
  final String? wantedTime;
  final DeliveryAddress? address;
  final DeliveryZone? zone;
  final String comment;
  final String? promoCode;

  int get total => itemsTotal - discount + deliveryFee;

  Map<String, dynamic> toPayload() => {
    'token': token,
    'method': method.name,
    'branch_id': branch.id,
    'customer_name': customer.name,
    'customer_phone': customer.phone,
    'payment': payment,
    'address': address?.label ?? '',
    'zone_id': zone?.id,
    'latitude': address?.latitude,
    'longitude': address?.longitude,
    'courier_note': address?.note ?? '',
    'comment': comment,
    'wanted_date': wantedDate,
    'wanted_time': wantedTime,
    'promo_code': promoCode ?? '',
    'expected_total': total,
    'items': [
      for (final line in lines)
        {'product_id': line.productId, 'quantity': line.quantity},
    ],
  };
}

class BakeryOrder {
  const BakeryOrder({
    required this.token,
    required this.number,
    required this.method,
    required this.branchId,
    required this.payment,
    required this.lines,
    required this.total,
    required this.status,
    required this.createdAt,
    this.itemsTotal = 0,
    this.deliveryFee = 0,
    this.discount = 0,
    this.promoCode,
    this.address,
    this.deliveryZone = '',
    this.latitude,
    this.longitude,
    this.wantedDate,
    this.wantedTime,
    this.comment = '',
  });

  factory BakeryOrder.fromJson(Map<String, dynamic> json) => BakeryOrder(
    token: _string(json['token']),
    number: _string(json['number']),
    method: OrderMethod.parse(json['method']),
    branchId: _string(json['branch_id']),
    payment: _string(json['payment']),
    lines: _maps(json['items']).map(OrderLine.fromJson).toList(),
    total: _int(json['total']),
    status: OrderStatus.parse(json['status']),
    createdAt: DateTime.tryParse(_string(json['created_at'])) ?? DateTime.now(),
    itemsTotal: _int(json['items_total']),
    deliveryFee: _int(json['delivery_fee']),
    discount: _int(json['discount']),
    promoCode: json['promo_code'] is String
        ? json['promo_code'] as String
        : null,
    address: json['address'] is String ? json['address'] as String : null,
    deliveryZone: _string(json['delivery_zone']),
    latitude: _double(json['latitude']),
    longitude: _double(json['longitude']),
    wantedDate: DateTime.tryParse(_string(json['wanted_date'])),
    wantedTime: json['wanted_time'] is String
        ? json['wanted_time'] as String
        : null,
    comment: _string(json['comment']),
  );

  final String token;
  final String number;
  final OrderMethod method;
  final String branchId;
  final String payment;
  final List<OrderLine> lines;
  final int total;
  final OrderStatus status;
  final DateTime createdAt;
  final int itemsTotal;
  final int deliveryFee;
  final int discount;
  final String? promoCode;
  final String? address;
  final String deliveryZone;
  final double? latitude;
  final double? longitude;
  final DateTime? wantedDate;
  final String? wantedTime;
  final String comment;

  Map<String, dynamic> toJson() => {
    'token': token,
    'number': number,
    'method': method.name,
    'branch_id': branchId,
    'payment': payment,
    'items': [for (final line in lines) line.toJson()],
    'total': total,
    'status': status.code,
    'created_at': createdAt.toUtc().toIso8601String(),
    'items_total': itemsTotal,
    'delivery_fee': deliveryFee,
    'discount': discount,
    'promo_code': promoCode,
    'address': address,
    'delivery_zone': deliveryZone,
    'latitude': latitude,
    'longitude': longitude,
    'wanted_date': wantedDate == null
        ? null
        : '${wantedDate!.year.toString().padLeft(4, '0')}-'
              '${wantedDate!.month.toString().padLeft(2, '0')}-'
              '${wantedDate!.day.toString().padLeft(2, '0')}',
    'wanted_time': wantedTime,
    'comment': comment,
  };
}
