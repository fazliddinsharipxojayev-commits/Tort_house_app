import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/bakery_models.dart';

/// Tashqi ilovalarni ochish. Hammasi `false` qaytarsa, ochib bo‘lmadi.
abstract final class Links {
  static Future<bool> open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> copy(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> call(String phone) =>
      open(Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^\d+]'), '')));

  /// Bo‘sh joylar `+` emas, `%20` bo‘lishi kerak: aks holda Telegram xabarda
  /// plyus belgilarini ko‘rsatadi.
  static Uri telegramUri(String username, {String? text}) => Uri.parse(
    text == null || text.isEmpty
        ? 'https://t.me/$username'
        : 'https://t.me/$username?text=${Uri.encodeComponent(text)}',
  );

  /// Telegram suhbatini tayyor xabar bilan ochadi: mijoz faqat «Yuborish»ni bosadi.
  static Future<bool> telegram(String username, {String? text}) =>
      open(telegramUri(username, text: text));

  static Future<bool> instagram(String username) =>
      open(Uri.https('instagram.com', '/$username'));

  /// Filialga yo‘l: admin panelda yozilgan havola, u bo‘lmasa kartadagi nuqta.
  static Future<bool> branch(Branch branch) async {
    final link = Uri.tryParse(branch.mapUrl);
    if (link != null && link.isScheme('https') && await open(link)) return true;
    final latitude = branch.latitude;
    final longitude = branch.longitude;
    if (latitude == null || longitude == null) return false;
    return open(mapPointUri(latitude, longitude));
  }

  static Uri mapPointUri(double latitude, double longitude) => Uri.https(
    'www.google.com',
    '/maps/search/',
    {'api': '1', 'query': '$latitude,$longitude'},
  );
}
