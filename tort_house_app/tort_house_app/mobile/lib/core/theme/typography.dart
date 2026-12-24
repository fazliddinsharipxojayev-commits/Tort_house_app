import 'package:material_ui/material_ui.dart';

import 'colors.dart';

/// Shriftlar ilova ichida (assets/fonts), shuning uchun internetsiz ham ishlaydi.
abstract final class AppTypography {
  static const sans = 'Manrope';
  static const serif = 'Fraunces';

  static const h1 = TextStyle(
    fontFamily: serif,
    fontSize: 23,
    fontWeight: FontWeight.w700,
    color: AppColors.burgundy,
    height: 1.15,
  );

  static const h2 = TextStyle(
    fontFamily: serif,
    fontSize: 19,
    fontWeight: FontWeight.w700,
    color: AppColors.burgundy,
    height: 1.2,
  );

  static const productTitle = TextStyle(
    fontFamily: serif,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.burgundy,
    height: 1.15,
  );

  static const body = TextStyle(
    fontFamily: sans,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.ink,
    height: 1.4,
  );

  static const bodyStrong = TextStyle(
    fontFamily: sans,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.3,
  );

  static const caption = TextStyle(
    fontFamily: sans,
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    color: AppColors.muted,
    height: 1.35,
  );

  static const price = TextStyle(
    fontFamily: sans,
    fontSize: 15,
    fontWeight: FontWeight.w800,
    color: AppColors.burgundy,
  );

  static const label = TextStyle(
    fontFamily: sans,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.5,
    color: AppColors.muted,
  );

  static const button = TextStyle(
    fontFamily: sans,
    fontSize: 15,
    fontWeight: FontWeight.w800,
  );
}
