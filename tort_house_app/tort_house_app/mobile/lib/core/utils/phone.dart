import 'package:flutter/services.dart';

/// «+998 90 123 45 67» ko‘rinishidagi raqamni «+998901234567» ga aylantiradi.
/// Raqam to‘liq bo‘lmasa, `null` qaytaradi.
String? normalizePhone(String input) {
  var digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.length == 9) digits = '998$digits';
  if (digits.length != 12 || !digits.startsWith('998')) return null;
  return '+$digits';
}

String formatPhone(String input) {
  final phone = normalizePhone(input);
  if (phone == null) return input;
  final d = phone.substring(4);
  return '+998 ${d.substring(0, 2)} ${d.substring(2, 5)} '
      '${d.substring(5, 7)} ${d.substring(7)}';
}

/// Foydalanuvchi faqat 9 ta raqam yozadi, bo‘sh joylar o‘zi qo‘yiladi.
class PhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    // To‘liq raqam nusxalab qo‘yilsa: +998 90 123 45 67 yoki 998901234567
    if (digits.length > 9 && digits.startsWith('998')) {
      digits = digits.substring(3);
    }
    if (digits.length > 9) digits = digits.substring(0, 9);
    final text = groupPhoneDigits(digits);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

String groupPhoneDigits(String digits) {
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i == 2 || i == 5 || i == 7) out.write(' ');
    out.write(digits[i]);
  }
  return out.toString();
}

/// Maydonga qo‘yish uchun: «+998901234567» → «90 123 45 67».
String phoneFieldText(String? phone) {
  final normalized = phone == null ? null : normalizePhone(phone);
  return normalized == null ? '' : groupPhoneDigits(normalized.substring(4));
}
