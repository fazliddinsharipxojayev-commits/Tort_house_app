import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/colors.dart';
import '../core/theme/dimens.dart';
import '../core/theme/motion.dart';
import '../core/theme/typography.dart';
import '../core/utils/money.dart';
import '../data/models/bakery_models.dart';
import '../state/app_providers.dart';
import 'app_icons.dart';
import 'app_image.dart';
import 'cart_actions.dart';
import 'effects.dart';
import 'pressable_scale.dart';

class ProductCard extends ConsumerWidget {
  const ProductCard({required this.product, super.key});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branch = ref.watch(branchProvider);
    final availabilityUnconfirmed =
        branch != null &&
        (!product.availableIn(branch.id) || product.stock == 0);
    final quantity = ref.watch(
      cartProvider.select((cart) => cart[product.id] ?? 0),
    );

    // Rasmning o‘z joyi: savatga uchish va sahifaga kattalashish shu yerdan.
    late BuildContext photo;
    return Material(
      color: AppColors.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.line),
      ),
      child: PressableScale(
        child: InkWell(
          onTap: () => openProduct(context, photo, product.id),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PhotoHero(
                      productId: product.id,
                      image: product.imageKey,
                      child: Builder(
                        builder: (context) {
                          photo = context;
                          return AppImage(product.imageKey);
                        },
                      ),
                    ),
                    if (product.tag case final tag?)
                      Positioned(top: 8, left: 8, child: ProductTag(tag)),
                    Positioned(
                      top: 2,
                      right: 2,
                      child: FavouriteButton(productId: product.id),
                    ),
                    if ((product.stock ?? 0) > 0)
                      Positioned(
                        left: 8,
                        bottom: 14,
                        child: StockBadge(product: product),
                      ),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: availabilityUnconfirmed
                          ? const _AvailabilityBadge()
                          : CardStepper(
                              quantity: quantity,
                              canIncrease:
                                  product.stock == null ||
                                  quantity < product.stock!,
                              onAdd: () => addProductToCart(
                                context,
                                ref,
                                product.id,
                                photo: photo,
                              ),
                              onIncrease: () => changeProductQuantity(
                                context,
                                ref,
                                product.id,
                                1,
                              ),
                              onDecrease: () => changeProductQuantity(
                                context,
                                ref,
                                product.id,
                                -1,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                      if (product.description.trim().isNotEmpty)
                        Text(
                          product.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.muted,
                            height: 1.2,
                          ),
                        ),
                      const SizedBox(height: 2),
                      Text(
                        formatMoney(product.price),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.price,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvailabilityBadge extends StatelessWidget {
  const _AvailabilityBadge();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xE6FFFFFF),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      'Hozircha mavjud emas',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.label.copyWith(
        color: AppColors.muted,
        fontSize: 9,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
    ),
  );
}

/// Tanlangan filialdagi mavjud qoldiqni ko‘rsatadi.
class StockBadge extends StatelessWidget {
  const StockBadge({required this.product, super.key});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final stock = product.stock;
    if (stock == null || stock <= 0) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xE6FFFFFF),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        '$stock ta bor',
        style: AppTypography.label.copyWith(
          color: AppColors.burgundy,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
          height: 1.1,
        ),
      ),
    );
  }
}

class ProductTag extends StatelessWidget {
  const ProductTag(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.sand,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      label,
      style: AppTypography.label.copyWith(
        color: AppColors.burgundy,
        fontWeight: FontWeight.w800,
        letterSpacing: 0,
        height: 1.1,
      ),
    ),
  );
}

class FavouriteButton extends ConsumerWidget {
  const FavouriteButton({required this.productId, super.key, this.size = 44});

  final String productId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favourite = ref.watch(
      favouritesProvider.select((ids) => ids.contains(productId)),
    );
    return Semantics(
      button: true,
      toggled: favourite,
      label: 'Tanlanganlar',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => toggleFavourite(context, ref, productId),
        child: SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: Color(0xE6FFFFFF),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Pop(
                  trigger: favourite,
                  child: AppIcon(
                    AppIconKind.heart,
                    size: 18,
                    filled: favourite,
                    color: AppColors.burgundy,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rasm ustidagi «+»: savatga tushgach, sonini shu yerning o‘zida o‘zgartiradi.
class CardStepper extends StatelessWidget {
  const CardStepper({
    required this.quantity,
    required this.onAdd,
    required this.onIncrease,
    required this.onDecrease,
    super.key,
    this.size = 40,
    this.canIncrease = true,
  });

  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final double size;
  final bool canIncrease;

  @override
  Widget build(BuildContext context) {
    final selected = quantity > 0;
    final foreground = selected ? AppColors.card : AppColors.burgundy;
    return Material(
      color: selected ? AppColors.burgundy : AppColors.card,
      shape: const StadiumBorder(),
      elevation: 3,
      shadowColor: const Color(0x4066001E),
      clipBehavior: Clip.antiAlias,
      child: AnimatedSize(
        duration: Motion.chipSelectionDuration,
        curve: Motion.slide,
        alignment: Alignment.centerRight,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              _StepButton(
                icon: AppIconKind.minus,
                label: 'Kamaytirish',
                size: size,
                color: foreground,
                onTap: onDecrease,
                enabled: true,
              ),
              RollingNumber(
                quantity,
                style: AppTypography.bodyStrong.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ],
            _StepButton(
              icon: AppIconKind.plus,
              label: 'Savatga qo‘shish',
              size: size,
              color: foreground,
              onTap: selected ? onIncrease : onAdd,
              enabled: canIncrease,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.label,
    required this.size,
    required this.color,
    required this.onTap,
    required this.enabled,
  });

  final AppIconKind icon;
  final String label;
  final double size;
  final Color color;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: enabled,
    label: label,
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: enabled ? onTap : null,
      child: SizedBox(
        width: size,
        height: size,
        child: Center(
          child: AppIcon(icon, size: 20, strokeWidth: 2.4, color: color),
        ),
      ),
    ),
  );
}

SliverGridDelegate _gridDelegate(BuildContext context, double width) {
  // Katta ekranlarda (planshet) ustunlar ko‘payadi.
  final columns = (width / 230).ceil().clamp(2, 5);
  final cardWidth = (width - AppDimens.gridGap * (columns - 1)) / columns;
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    crossAxisSpacing: AppDimens.gridGap,
    mainAxisSpacing: AppDimens.gridGap,
    mainAxisExtent: cardWidth + 24 + MediaQuery.textScalerOf(context).scale(60),
  );
}

class ProductGrid extends StatelessWidget {
  const ProductGrid({required this.products, super.key});

  final List<Product> products;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => GridView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: products.length,
      gridDelegate: _gridDelegate(context, constraints.maxWidth),
      itemBuilder: (context, index) => ProductCard(product: products[index]),
    ),
  );
}

/// Uzun ro‘yxatlar uchun: faqat ekranda ko‘ringan kartalar chiziladi.
class SliverProductGrid extends StatelessWidget {
  const SliverProductGrid({required this.products, super.key});

  final List<Product> products;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) => SliverGrid.builder(
      itemCount: products.length,
      gridDelegate: _gridDelegate(context, constraints.crossAxisExtent),
      itemBuilder: (context, index) => ProductCard(product: products[index]),
    ),
  );
}
