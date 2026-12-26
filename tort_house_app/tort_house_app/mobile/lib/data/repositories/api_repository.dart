import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../local_store.dart';
import '../models/bakery_models.dart';
import 'mock_repository.dart';
import 'repository.dart';

/// Render API bilan bitta backend. Internet bo‘lmasa, oxirgi yuklangan menyu
/// (u ham bo‘lmasa, ilova ichidagi nusxa) ko‘rsatiladi.
class ApiRepository implements Repository {
  ApiRepository({required String baseUrl, required this.store, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: '${baseUrl.replaceAll(RegExp(r'/+$'), '')}/v1/',
              connectTimeout: const Duration(seconds: 10),
              sendTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              contentType: Headers.jsonContentType,
            ),
          );

  static const _catalogKey = 'catalog';

  final Dio _dio;
  final LocalStore store;

  @override
  Catalog get initialCatalog =>
      store.readJson<Catalog>(
        _catalogKey,
        (json) => Catalog.fromJson((json! as Map).cast<String, dynamic>()),
      ) ??
      MockRepository.catalog;

  @override
  Future<Catalog> getCatalog() async {
    final json = await _guard(() async {
      try {
        return (await _dio.get<Object?>('catalog')).data;
      } on DioException {
        // Mobil internetda birinchi so‘rov tez-tez uziladi: bir marta takrorlaymiz.
        return (await _dio.get<Object?>('catalog')).data;
      }
    });
    if (json is! Map ||
        json['products'] is! List ||
        json['branches'] is! List) {
      throw const OrderFailure('UNKNOWN');
    }
    final map = json.cast<String, dynamic>();
    final catalog = Catalog.fromJson(map);
    store.writeJson(_catalogKey, map);
    return catalog;
  }

  @override
  Stream<void> watchCatalogChanges() async* {
    while (true) {
      try {
        final response = await _dio.get<ResponseBody>(
          'catalog/events',
          options: Options(
            responseType: ResponseType.stream,
            receiveTimeout: Duration.zero,
          ),
        );
        final body = response.data;
        if (body == null) throw const OrderFailure('UNKNOWN');
        await for (final line
            in body.stream
                .cast<List<int>>()
                .transform(utf8.decoder)
                .transform(const LineSplitter())) {
          if (line.startsWith('data: changed')) yield null;
        }
      } catch (_) {}
      await Future<void>.delayed(const Duration(seconds: 3));
    }
  }

  @override
  Future<BakeryOrder> createOrder(OrderDraft draft) async => _order(
    await _guard(
      () => _dio
          .post<Object?>('orders', data: draft.toPayload())
          .then((response) => response.data),
    ),
  );

  @override
  Future<BakeryOrder> cancelOrder(String token) async => _order(
    await _guard(
      () => _dio
          .post<Object?>('orders/${Uri.encodeComponent(token)}/cancel')
          .then((response) => response.data),
    ),
  );

  @override
  Future<List<BakeryOrder>> getOrders(List<String> tokens) async {
    if (tokens.isEmpty) return const [];
    final json = await _guard(
      () => _dio
          .post<Object?>(
            'orders/lookup',
            data: {'tokens': tokens.take(50).toList()},
          )
          .then((response) => response.data),
    );
    if (json is! List) throw const OrderFailure('UNKNOWN');
    return [
      for (final item in json)
        BakeryOrder.fromJson((item as Map).cast<String, dynamic>()),
    ];
  }

  BakeryOrder _order(Object? json) {
    if (json is! Map) throw const OrderFailure('UNKNOWN');
    return BakeryOrder.fromJson(json.cast<String, dynamic>());
  }

  Future<Object?> _guard(Future<Object?> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final data = error.response?.data;
      if (data is Map && data['message'] is String && data['code'] == 'P0001') {
        throw OrderFailure(data['message'] as String);
      }
      if (error.response == null) throw OrderFailure.offline;
      throw const OrderFailure('UNKNOWN');
    }
  }
}
