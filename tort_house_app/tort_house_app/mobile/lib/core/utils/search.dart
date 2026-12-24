/// Qidiruv uchun soddalashtirish: «Yangiqo‘rg‘on», «yangiqo'rg'on» va
/// «yangiqorgon» bir xil hisoblanadi.
String searchKey(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r"[‘’ʻʼ`'´]"), '')
    .replaceAll('ё', 'е')
    .replaceAll(RegExp(r'[^0-9a-zа-яўқғҳ]+'), ' ')
    .trim();

/// So‘rovdagi har bir so‘z matnning istalgan joyida bo‘lsa, mos keladi.
bool matchesSearch(String query, Iterable<String> fields) {
  final words = searchKey(query).split(' ').where((word) => word.isNotEmpty);
  final haystack = fields.map(searchKey).join(' ');
  return words.every(haystack.contains);
}
