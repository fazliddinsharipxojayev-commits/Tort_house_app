import 'package:flutter_test/flutter_test.dart';
import 'package:tort_house/core/utils/links.dart';
import 'package:tort_house/core/utils/order_text.dart';
import 'package:tort_house/core/utils/phone.dart';
import 'package:tort_house/core/utils/search.dart';
import 'package:tort_house/data/location_service.dart';
import 'package:tort_house/data/models/bakery_models.dart';
import 'package:tort_house/features/checkout/order_time.dart';

import 'helpers.dart';

void main() {
  const shop = Branch(id: 'a', name: 'A');
  const short = Branch(id: 'b', name: 'B', opensAt: '09:00', closesAt: '18:00');
  const always = Branch(id: 'c', name: 'C', opensAt: '00:00');

  group('buyurtma vaqti', () {
    test('bugun faqat kamida ikki soatdan keyingi soatlar', () {
      final slots = OrderTime.slots(shop, at(0), at(14, 10));
      expect(slots.first, '16:11');
      expect(slots.last, '23:00');
    });

    test('buyurtma torti ham kamida ikki soatdan keyin tanlanadi', () {
      final days = OrderTime.days(shop, at(14));
      expect(days.first, DateTime(2026, 12, 22));
      expect(OrderTime.slots(shop, days.first, at(14)).first, '16:01');
    });

    test('aniq ikki soatlik vaqt yopilishdan oldin ham taklif qilinadi', () {
      expect(OrderTime.slots(short, at(0), at(15, 5)).first, '17:06');
    });

    test('ikki soatlik tayyorlanish filial yopilishidan oshsa ertaga', () {
      expect(OrderTime.days(short, at(17, 30)).first, DateTime(2026, 12, 23));
      expect(OrderTime.days(short, at(19)).first, DateTime(2026, 12, 23));
      expect(OrderTime.slots(short, at(0), at(17, 30)), isEmpty);
    });

    test('kecha-kunduz ishlaydigan filial', () {
      expect(always.hours, 'Kecha-kunduz');
      expect(shop.hours, '08:00 dan 00:00 gacha');
      expect(always.isOpenAt(at(3)), isTrue);
      expect(
        OrderTime.slots(always, DateTime(2026, 12, 23), at(3)),
        hasLength(24),
      );
    });

    test('yil almashganda kun nomlari to‘g‘ri', () {
      final now = DateTime(2026, 12, 31, 12);
      expect(dayLabel(DateTime(2026, 12, 31), now), 'Bugun, 31-dekabr');
      expect(dayLabel(DateTime(2027), now), 'Ertaga');
      expect(dayLabel(DateTime(2027, 1, 2), now), 'Sha, 2-yanvar');
    });
  });

  test('telefon raqami turli yozuvda ham to‘g‘ri o‘qiladi', () {
    expect(normalizePhone('90 123 45 67'), '+998901234567');
    expect(normalizePhone('+998 (90) 123-45-67'), '+998901234567');
    expect(normalizePhone('12345'), isNull);
    expect(normalizePhone('+7 901 234 56 78'), isNull);
    expect(formatPhone('+998901234567'), '+998 90 123 45 67');
  });

  test('qidiruv tutuq belgisi va katta harfga qaramaydi', () {
    expect(matchesSearch("yangiqo'rgon", ['Yangiqo‘rg‘on filial']), isTrue);
    expect(matchesSearch('TORT mehr', ['Yurakli tort "Mehr"']), isTrue);
    expect(matchesSearch('kofe', ['Tort']), isFalse);
  });

  test('manzil yozuvi: tushunarsiz kodlar tashlanadi', () {
    expect(
      placeLabel(street: 'Navro‘z ko‘chasi', house: '5', town: 'Chortoq'),
      'Navro‘z ko‘chasi 5, Chortoq',
    );
    expect(placeLabel(street: 'Unnamed Road', town: 'Uychi'), 'Uychi');
    expect(placeLabel(street: '3RH2+4X'), isNull);
  });

  test('maxsus tort xabari faqat to‘ldirilgan qatorlardan iborat', () {
    expect(
      customCakeMessage(sample: 'To‘y torti', people: '30+ kishi'),
      'Assalomu alaykum! Maxsus tort buyurtma qilmoqchiman.\n\n'
      'Namuna: To‘y torti\nNecha kishiga: 30+ kishi',
    );
  });

  test('Telegram havolasida bo‘sh joy plyusga aylanmaydi', () {
    final uri = Links.telegramUri('tort_house_chartak', text: 'Salom, 1+1 & 2');
    expect(uri.toString(), isNot(contains('+')));
    expect(uri.queryParameters['text'], 'Salom, 1+1 & 2');
  });
}
