import 'package:material_ui/material_ui.dart';

import '../core/theme/colors.dart';
import 'effects.dart';

class QtyControl extends StatelessWidget {
  const QtyControl({
    required this.quantity,
    required this.onDecrease,
    required this.onIncrease,
    super.key,
    this.small = false,
  });

  final int quantity;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final size = small ? 30.0 : 38.0;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: BorderRadius.circular(99),
      ),
      padding: EdgeInsets.all(small ? 2 : 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _QtyButton(
            label: '−',
            semantics: 'Kamaytirish',
            size: size,
            onPressed: onDecrease,
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: small ? 8 : 12),
            child: RollingNumber(
              quantity,
              style: TextStyle(
                fontSize: small ? 13 : 15,
                fontWeight: FontWeight.w800,
                color: AppColors.burgundy,
              ),
            ),
          ),
          _QtyButton(
            label: '+',
            semantics: 'Ko‘paytirish',
            size: size,
            onPressed: onIncrease,
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({
    required this.label,
    required this.semantics,
    required this.size,
    required this.onPressed,
  });

  final String label;
  final String semantics;
  final double size;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: Material(
      color: AppColors.cream,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Center(
          child: Text(
            label,
            semanticsLabel: semantics,
            style: TextStyle(
              color: AppColors.burgundy,
              fontSize: label == '+' ? 20 : 22,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ),
      ),
    ),
  );
}
