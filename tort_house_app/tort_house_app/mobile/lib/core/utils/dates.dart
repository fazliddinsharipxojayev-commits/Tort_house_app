const _months = [
  'yanvar',
  'fevral',
  'mart',
  'aprel',
  'may',
  'iyun',
  'iyul',
  'avgust',
  'sentabr',
  'oktabr',
  'noyabr',
  'dekabr',
];
const _weekdays = [
  'dushanba',
  'seshanba',
  'chorshanba',
  'payshanba',
  'juma',
  'shanba',
  'yakshanba',
];
const weekdayNamesShort = ['Du', 'Se', 'Cho', 'Pay', 'Ju', 'Sha', 'Yak'];

/// Do‘kon Toshkent vaqtida ishlaydi, telefon boshqa vaqt mintaqasida bo‘lsa ham.
DateTime tashkentNow([DateTime? now]) {
  final t = (now ?? DateTime.now()).toUtc().add(const Duration(hours: 5));
  return DateTime(t.year, t.month, t.day, t.hour, t.minute);
}

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime addDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

/// Yangi yil mavsumi: bosh sahifadagi bannerda yengil qor yog‘adi.
bool isSnowSeason(DateTime date) =>
    (date.month == 12 && date.day >= 10) || (date.month == 1 && date.day <= 14);

String isoDate(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String formatDay(DateTime date) => '${date.day}-${_months[date.month - 1]}';

String formatDayLong(DateTime date) =>
    '${formatDay(date)}, ${_weekdays[date.weekday - 1]}';

/// «Dekabr 2026»
String formatMonth(DateTime date) {
  final name = _months[date.month - 1];
  return '${name[0].toUpperCase()}${name.substring(1)} ${date.year}';
}

String weekdayShort(DateTime date) => weekdayNamesShort[date.weekday - 1];

String formatMoment(DateTime moment) {
  final t = tashkentNow(moment);
  return '${formatDay(t)}, ${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';
}
