import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import '../core/utils/money.dart';
import '../state/app_providers.dart';
import 'app_icons.dart';
import 'bottom_sheet_host.dart';
import 'pressable_scale.dart';

/// Bonus kartasi: QR mijozning telefon raqamini bildiradi, balans esa
/// topshirilgan buyurtmalardan hisoblanadi.
class LoyaltyCard extends ConsumerWidget {
  const LoyaltyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customer = ref.watch(customerProvider);
    final balance = ref.watch(bonusBalanceProvider);
    final percent = ref.watch(settingsProvider).bonusPercent;

    return PressableScale(
      child: Material(
        color: AppColors.gold,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => customer == null
              ? showLoginSheet(context, ref)
              : showAppSheet<void>(
                  context,
                  builder: (_) => _BonusSheet(
                    phone: customer.phone,
                    balance: balance,
                    percent: percent,
                  ),
                ),
          child: Ink(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.sand, AppColors.gold],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer == null
                            ? 'Bonus kartangizni oching'
                            : 'QR kodni kassirga ko‘rsating',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.burgundy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Balans: ${formatAmount(balance)} bal',
                        style: AppTypography.h2.copyWith(fontSize: 21),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Holati: Asosiy · $percent% keshbek',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.burgundy,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 84,
                  height: 84,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: customer == null
                      ? const Center(
                          child: AppIcon(
                            AppIconKind.plus,
                            size: 34,
                            color: AppColors.burgundy,
                          ),
                        )
                      : QrView(customer.phone),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BonusSheet extends StatelessWidget {
  const _BonusSheet({
    required this.phone,
    required this.balance,
    required this.percent,
  });

  final String phone;
  final int balance;
  final int percent;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
    child: Column(
      children: [
        Text(
          'Balans: ${formatAmount(balance)} bal',
          textAlign: TextAlign.center,
          style: AppTypography.productTitle.copyWith(fontSize: 26),
        ),
        const SizedBox(height: 16),
        Container(
          width: 220,
          height: 220,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.gold, width: 1.5),
          ),
          child: QrView(phone),
        ),
        const SizedBox(height: 14),
        const Text(
          'QR kodni kassirga ko‘rsating',
          textAlign: TextAlign.center,
          style: AppTypography.bodyStrong,
        ),
        const SizedBox(height: 4),
        Text(
          'Ilovadagi buyurtma topshirilgach, summasining $percent foizi bal bo‘lib qo‘shiladi',
          textAlign: TextAlign.center,
          style: AppTypography.body.copyWith(color: AppColors.muted),
        ),
      ],
    ),
  );
}

class QrView extends StatelessWidget {
  const QrView(this.data, {super.key});

  final String data;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Bonus QR kodi',
    child: CustomPaint(size: Size.infinite, painter: _QrPainter(data)),
  );
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.data)
    : _image = QrImage(
        QrCode(
          payload: QrPayload.fromString(data),
          errorCorrectLevel: QrErrorCorrectLevel.medium,
        ),
      );

  final String data;
  final QrImage _image;

  @override
  void paint(Canvas canvas, Size size) {
    final count = _image.moduleCount;
    final cell = size.shortestSide / count;
    final paint = Paint()
      ..color = AppColors.burgundy
      ..isAntiAlias = false;
    for (var row = 0; row < count; row++) {
      for (var column = 0; column < count; column++) {
        if (_image.isDark(row, column)) {
          canvas.drawRect(
            Rect.fromLTRB(
              column * cell,
              row * cell,
              (column + 1) * cell + 0.3,
              (row + 1) * cell + 0.3,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) =>
      oldDelegate.data != data;
}
