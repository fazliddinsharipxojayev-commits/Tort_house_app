import 'dart:async';

import '../models/bakery_models.dart';

/// Buyurtma yuborishdagi xato. [code] bazadan keladi, [message] mijozga ko‘rsatiladi.
class OrderFailure implements Exception {
  const OrderFailure(this.code);

  final String code;

  static const offline = OrderFailure('OFFLINE');

  /// Katalog o‘zgargan: ilova uni qayta yuklashi kerak.
  bool get catalogChanged =>
      code == 'PRICE_CHANGED' ||
      code == 'ITEM_UNAVAILABLE' ||
      code == 'NOT_ENOUGH' ||
      code == 'BRANCH_UNAVAILABLE' ||
      code == 'BAD_ZONE' ||
      code == 'DELIVERY_DISABLED';

  bool get promoProblem => code == 'BAD_PROMO' || code == 'PROMO_FIRST_ONLY';

  String get message => switch (code) {
    'OFFLINE' =>
      'Internetga ulanib bo‘lmadi. Aloqani tekshirib, qayta urinib ko‘ring.',
    'ORDERS_DISABLED' =>
      'Hozircha ilova orqali buyurtma qabul qilinmayapti. Telegram orqali yozing.',
    'BAD_NAME' => 'Ismingizni yozing.',
    'BAD_PHONE' => 'Telefon raqamingizni to‘liq yozing.',
    'BRANCH_UNAVAILABLE' => 'Bu filial hozir ishlamayapti. Boshqasini tanlang.',
    'TOO_MANY_ORDERS' =>
      'Bu raqamdan juda ko‘p buyurtma yuborildi. Birozdan keyin urinib ko‘ring.',
    'EMPTY_CART' => 'Savatingiz bo‘sh.',
    'ITEM_UNAVAILABLE' =>
      'Savatdagi mahsulotlardan biri bu filialda tugadi. Savatni tekshiring.',
    'NOT_ENOUGH' =>
      'Filialda buncha qolmagan. Sonini kamaytiring yoki ertangi kunni tanlang.',
    'TOO_EARLY' =>
      'Buyurtma kamida 2 soatdan keyin tayyor bo‘ladi. Keyinroq vaqtni tanlang.',
    'BAD_DATE' || 'BAD_TIME' => 'Vaqtni qayta tanlang.',
    'BRANCH_CLOSED' => 'Filial hozir yopiq. Boshqa vaqtni tanlang.',
    'DELIVERY_DISABLED' =>
      'Bu filial hozir yetkazib bermayapti. Olib ketishni tanlang.',
    'BAD_LOCATION' => 'Manzilni kartadan tanlang.',
    'BAD_ZONE' => 'Qaysi mahalla yoki joyga yetkazishni tanlang.',
    'TOO_FAR' =>
      'Bu manzil tanlangan filialdan juda uzoq. Yaqinroq filialni tanlang.',
    'BAD_PROMO' => 'Bunday promokod yo‘q yoki muddati tugagan.',
    'PROMO_FIRST_ONLY' => 'Bu promokod faqat birinchi buyurtma uchun.',
    'PRICE_CHANGED' =>
      'Narxlar yangilandi. Yangi summani tekshirib, qayta tasdiqlang.',
    'CANNOT_CANCEL' =>
      'Buyurtma allaqachon qabul qilingan. Bekor qilish uchun filialga qo‘ng‘iroq qiling.',
    _ => 'Buyurtma yuborilmadi. Birozdan keyin qayta urinib ko‘ring.',
  };

  @override
  String toString() => 'OrderFailure($code)';
}

abstract interface class Repository {
  /// Internetni kutmasdan darhol ko‘rsatiladigan menyu.
  Catalog get initialCatalog;

  /// Yangi menyu. Yuklab bo‘lmasa, [OrderFailure] beradi.
  Future<Catalog> getCatalog();
  Stream<void> watchCatalogChanges();
  Future<BakeryOrder> createOrder(OrderDraft draft);
  Future<List<BakeryOrder>> getOrders(List<String> tokens);
  Future<BakeryOrder> cancelOrder(String token);
}
