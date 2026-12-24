String formatMoney(int amount) {
  final digits = amount.abs().toString();
  final grouped = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) {
      grouped.write(' ');
    }
    grouped.write(digits[index]);
  }
  return '${amount < 0 ? '-' : ''}$grouped so\'m';
}

/// Ustma-ust yozilgan qisqa narx: «189 000» (valyutasiz).
String formatAmount(int amount) => formatMoney(amount).replaceAll(" so'm", '');
