import '../../data/models/bakery_models.dart';
import 'dates.dart';
import 'links.dart';
import 'money.dart';
import 'phone.dart';

/// Adminga Telegramda yuboriladigan tayyor xabarlar.
String customCakeMessage({
  String? sample,
  String? sampleUrl,
  String? branch,
  String? people,
  DateTime? date,
  String? time,
  String inscription = '',
  String wishes = '',
  Customer? customer,
}) => [
  'Assalomu alaykum! Maxsus tort buyurtma qilmoqchiman.',
  '',
  if (sample != null) 'Namuna: $sample',
  ?sampleUrl,
  if (people != null) 'Necha kishiga: $people',
  if (date != null)
    'Kerakli vaqt: ${formatDayLong(date)}${time == null ? '' : ', $time'}',
  if (branch != null) 'Filial: $branch',
  if (inscription.trim().isNotEmpty) 'Yozuvi: ${inscription.trim()}',
  if (wishes.trim().isNotEmpty) 'Istaklarim: ${wishes.trim()}',
  if (customer != null) ...[
    '',
    '${customer.name}, ${formatPhone(customer.phone)}',
  ],
].join('\n');

/// Internet uzilib, buyurtma bazaga tushmasa, xuddi shu buyurtma Telegramga boradi.
String orderMessage(OrderDraft draft) {
  final address = draft.address;
  final date = DateTime.parse(draft.wantedDate);
  return [
    'Assalomu alaykum! Ilovadan buyurtma:',
    '',
    for (final line in draft.lines)
      '${line.name}, ${line.quantity} ta: ${formatMoney(line.total)}',
    '',
    if (draft.discount > 0)
      'Chegirma (${draft.promoCode}): ${formatMoney(-draft.discount)}',
    if (draft.deliveryFee > 0)
      'Yetkazib berish: ${formatMoney(draft.deliveryFee)}',
    'Jami: ${formatMoney(draft.total)}',
    'To‘lov: ${draft.payment}',
    '',
    '${draft.method.label}, ${draft.branch.label}',
    'Vaqti: ${draft.wantedTime == null ? 'imkon qadar tez' : '${formatDay(date)}, ${draft.wantedTime}'}',
    if (address != null) ...[
      if (draft.zone case final zone?) 'Joyi: ${zone.name}',
      'Manzil: ${address.label}',
      Links.mapPointUri(address.latitude, address.longitude).toString(),
      if (address.note.isNotEmpty) 'Kuryerga: ${address.note}',
    ],
    if (draft.comment.isNotEmpty) 'Izoh: ${draft.comment}',
    '',
    '${draft.customer.name}, ${formatPhone(draft.customer.phone)}',
  ].join('\n');
}
