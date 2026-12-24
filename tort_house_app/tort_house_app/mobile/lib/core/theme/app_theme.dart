import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'dimens.dart';
import 'typography.dart';

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: false,
    scaffoldBackgroundColor: AppColors.cream,
    fontFamily: AppTypography.sans,
    colorScheme: const ColorScheme.light(
      primary: AppColors.burgundy,
      onPrimary: AppColors.card,
      secondary: AppColors.gold,
      onSecondary: AppColors.burgundy,
      surface: AppColors.card,
      onSurface: AppColors.ink,
      error: AppColors.danger,
      onError: AppColors.card,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );

  OutlineInputBorder border(Color color, [double width = 1.2]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimens.buttonRadius),
        borderSide: BorderSide(color: color, width: width),
      );

  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppDimens.buttonRadius),
  );

  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineSmall: AppTypography.h1,
      titleLarge: AppTypography.productTitle,
      // TextField yozuvi shu uslubni oladi.
      titleMedium: AppTypography.bodyStrong.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      bodyMedium: AppTypography.body,
      bodyLarge: AppTypography.bodyStrong,
      bodySmall: AppTypography.caption,
      labelSmall: AppTypography.label,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.cream,
      foregroundColor: AppColors.burgundy,
      elevation: 0,
      centerTitle: false,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.burgundy,
      selectionColor: AppColors.gold,
      selectionHandleColor: AppColors.burgundy,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: AppTypography.body.copyWith(color: AppColors.muted),
      errorMaxLines: 2,
      border: border(AppColors.line),
      enabledBorder: border(AppColors.line),
      focusedBorder: border(AppColors.burgundy, 1.6),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger, 1.6),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.burgundy,
        foregroundColor: AppColors.card,
        disabledBackgroundColor: AppColors.line,
        disabledForegroundColor: AppColors.muted,
        minimumSize: const Size(0, 50),
        shape: buttonShape,
        textStyle: AppTypography.button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.burgundy,
        side: const BorderSide(color: AppColors.burgundy, width: 1.4),
        minimumSize: const Size(0, 48),
        shape: buttonShape,
        textStyle: AppTypography.button,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.burgundy,
        textStyle: AppTypography.button.copyWith(fontSize: 14),
      ),
    ),
  );
}
