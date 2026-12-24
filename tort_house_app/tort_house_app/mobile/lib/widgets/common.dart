import 'package:material_ui/material_ui.dart';

import '../core/theme/colors.dart';
import '../core/theme/dimens.dart';
import '../core/theme/typography.dart';
import 'app_icons.dart';
import 'pressable_scale.dart';

class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    required this.icon,
    required this.onTap,
    required this.label,
    super.key,
    this.size = 44,
    this.iconSize = 22,
    this.color = AppColors.burgundy,
    this.background = AppColors.card,
    this.filled = false,
    this.elevated = false,
  });

  final AppIconKind icon;
  final VoidCallback? onTap;

  /// Ekran o‘quvchi uchun nom.
  final String label;
  final double size;
  final double iconSize;
  final Color color;
  final Color background;
  final bool filled;
  final bool elevated;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: PressableScale(
      child: Material(
        color: background,
        elevation: elevated ? 3 : 0,
        shadowColor: const Color(0x3366001E),
        shape: CircleBorder(
          side: elevated
              ? BorderSide.none
              : const BorderSide(color: AppColors.line),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Center(
              child: AppIcon(
                icon,
                size: iconSize,
                color: color,
                filled: filled,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Oq, chegarali quti: rasmiylashtirish, buyurtma va profil bo‘limlari uchun.
class SurfaceBox extends StatelessWidget {
  const SurfaceBox({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.card,
    this.borderColor = AppColors.line,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: borderColor),
    ),
    child: child,
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(text, style: AppTypography.bodyStrong)),
      ?trailing,
    ],
  );
}

class NoticeBox extends StatelessWidget {
  const NoticeBox({
    required this.text,
    super.key,
    this.icon = AppIconKind.info,
    this.color = AppColors.burgundy,
    this.background = AppColors.warnBg,
    this.trailing,
  });

  final String text;
  final AppIconKind icon;
  final Color color;
  final Color background;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon(icon, size: 18, color: color),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: AppTypography.caption.copyWith(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Tanlanadigan yumaloq tugma (kun, soat, to‘lov usuli).
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? AppColors.burgundy : AppColors.card,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.burgundy : AppColors.line,
          width: 1.2,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 42),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: AppTypography.body.copyWith(
                color: selected ? AppColors.card : AppColors.ink,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    required this.message,
    super.key,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/logo_icon_burgundy.png',
          width: 92,
          height: 80,
          excludeFromSemantics: true,
        ),
        const SizedBox(height: 18),
        Text(title, textAlign: TextAlign.center, style: AppTypography.h1),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppTypography.body.copyWith(color: AppColors.muted),
        ),
        if (actionLabel != null) ...[
          const SizedBox(height: 20),
          FilledButton(
            onPressed: onAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(actionLabel!),
            ),
          ),
        ],
      ],
    ),
  );
}

/// Sahifaning pastiga yopishgan amal paneli.
class BottomActionPanel extends StatelessWidget {
  const BottomActionPanel({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.card,
      border: Border(top: BorderSide(color: AppColors.line)),
      boxShadow: [
        BoxShadow(
          color: Color(0x1466001E),
          blurRadius: 18,
          offset: Offset(0, -6),
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimens.pagePadding,
          12,
          AppDimens.pagePadding,
          12,
        ),
        child: child,
      ),
    ),
  );
}
