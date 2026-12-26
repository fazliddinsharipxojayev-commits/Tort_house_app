import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tort_house/app.dart';
import 'package:tort_house/core/router.dart';
import 'package:tort_house/core/utils/dates.dart';
import 'package:tort_house/data/local_store.dart';
import 'package:tort_house/data/location_service.dart';
import 'package:tort_house/data/models/bakery_models.dart';
import 'package:tort_house/data/repositories/mock_repository.dart';
import 'package:tort_house/data/repositories/repository.dart';
import 'package:tort_house/state/app_providers.dart';
import 'package:tort_house/widgets/common.dart';
import 'package:tort_house/widgets/map_view.dart';

/// Haqiqiy shriftlarsiz matn kengligi noto‘g‘ri chiqadi.
Future<void> loadAppFonts() async {
  for (final (family, weights) in [
    ('Manrope', ['400', '500', '600', '700', '800']),
    ('Fraunces', ['600', '700']),
  ]) {
    final loader = FontLoader(family);
    for (final weight in weights) {
      final bytes = File('assets/fonts/$family-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

final _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

/// Karta internetsiz ochiladi.
class BlankTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(_pixel);
}

class FakeLocation implements LocationService {
  FakeLocation({
    this.result = const LocationResult.found(41.0705, 71.8190),
    this.label = 'Navro‘z ko‘chasi 5, Chortoq',
  });

  LocationResult result;
  String? label;
  final opened = <LocationProblem>[];

  @override
  Future<LocationResult> current() async => result;

  @override
  Future<String?> describe(double latitude, double longitude) async => label;

  @override
  Future<void> openSettings(LocationProblem problem) async =>
      opened.add(problem);
}

/// Yuborilgan buyurtmalarni eslab qoladi va kerakli xatoni qaytaradi.
class FakeRepository extends MockRepository {
  FakeRepository([
    this.settings = const ShopSettings(),
    this.zones = const {},
    this.products,
  ]);

  final ShopSettings settings;

  /// Filial → yetkazish joylari.
  final Map<String, List<DeliveryZone>> zones;
  final List<Product>? products;

  @override
  Catalog get initialCatalog => Catalog(
    branches: [
      for (final branch in MockRepository.branches)
        Branch.fromJson({
          ...branch.toJson(),
          'delivery_zones': [
            for (final zone in zones[branch.id] ?? const <DeliveryZone>[])
              zone.toJson(),
          ],
        }),
    ],
    categories: MockRepository.categories,
    products: products ?? MockRepository.products,
    banners: MockRepository.banners,
    promos: MockRepository.promos,
    settings: settings,
  );

  @override
  Future<Catalog> getCatalog() async => initialCatalog;

  final sent = <OrderDraft>[];
  final failures = <OrderFailure>[];

  @override
  Future<BakeryOrder> createOrder(OrderDraft draft) async {
    sent.add(draft);
    if (failures.isNotEmpty) throw failures.removeAt(0);
    return super.createOrder(draft);
  }
}

class AppUnderTest {
  AppUnderTest(this.container, this.router, this.repository, this.location);

  final ProviderContainer container;
  final GoRouter router;
  final FakeRepository repository;
  final FakeLocation location;

  String get path => router.state.uri.toString();
}

Future<AppUnderTest> pumpApp(
  WidgetTester tester, {
  String path = '/',
  Size size = const Size(390, 844),
  double textScale = 1,
  LocalStore? store,
  FakeLocation? location,
  ShopSettings settings = const ShopSettings(),
  Map<String, List<DeliveryZone>> zones = const {},
  List<Product>? products,
  // Birinchi ochilishdagi filial ekranini sinash uchun `null`.
  String? branch = 'chortoq',
  void Function(ProviderContainer container)? before,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final repository = FakeRepository(settings, zones, products);
  final place = location ?? FakeLocation();
  final container = ProviderContainer(
    overrides: [
      localStoreProvider.overrideWithValue(store ?? MemoryStore()),
      repositoryProvider.overrideWithValue(repository),
      locationServiceProvider.overrideWithValue(place),
      mapTileProvider.overrideWithValue(BlankTiles.new),
    ],
  );
  addTearDown(container.dispose);
  if (branch != null && container.read(branchProvider) == null) {
    container
        .read(branchProvider.notifier)
        .select(
          container.read(branchesProvider).firstWhere((b) => b.id == branch),
        );
  }
  before?.call(container);
  final router = createRouter(initialLocation: path);
  addTearDown(router.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TortHouseApp(router: router, skipSplash: true),
    ),
  );
  await settle(tester);
  return AppUnderTest(container, router, repository, place);
}

/// Bannerlar o‘zi aylanadi, shuning uchun `pumpAndSettle` hech qachon tugamaydi.
Future<void> settle(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

Future<void> selectFirstCheckoutTime(WidgetTester tester) async {
  final firstTime = find
      .byWidgetPredicate(
        (widget) =>
            widget is ChoicePill &&
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith(
              'checkout-time-',
            ),
      )
      .first;
  await tester.tap(firstTime);
}

const home = DeliveryAddress(
  latitude: 41.0705,
  longitude: 71.8190,
  label: 'Navro‘z ko‘chasi 5, Chortoq',
);

Branch branch(String id) =>
    MockRepository.branches.firstWhere((item) => item.id == id);

BakeryOrder sampleOrder({
  OrderStatus status = OrderStatus.created,
  OrderMethod method = OrderMethod.delivery,
  String token = 'token-1',
}) => BakeryOrder(
  token: token,
  number: 'TH-1001',
  status: status,
  method: method,
  branchId: 'chortoq',
  payment: 'Naqd',
  lines: const [
    OrderLine(
      productId: 'p1',
      quantity: 2,
      name: 'Yurakli tort "Mehr"',
      price: 189000,
    ),
  ],
  itemsTotal: 378000,
  deliveryFee: method == OrderMethod.delivery ? 15000 : 0,
  discount: 0,
  total: method == OrderMethod.delivery ? 393000 : 378000,
  createdAt: DateTime.utc(2026, 12, 22, 7),
  wantedDate: DateTime(2026, 12, 25),
  wantedTime: '10:00',
  address: method == OrderMethod.delivery ? home.label : null,
  latitude: method == OrderMethod.delivery ? home.latitude : null,
  longitude: method == OrderMethod.delivery ? home.longitude : null,
);

DateTime at(int hour, [int minute = 0]) => DateTime(2026, 12, 22, hour, minute);

DateTime get today => dateOnly(tashkentNow());
