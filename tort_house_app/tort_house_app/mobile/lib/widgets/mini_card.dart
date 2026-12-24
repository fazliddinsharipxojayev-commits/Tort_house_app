import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import '../core/utils/money.dart';
import '../data/models/bakery_models.dart';
import '../state/app_providers.dart';
import 'app_image.dart';
import 'cart_actions.dart';
import 'effects.dart';
import 'pressable_scale.dart';
import 'product_card.dart';

class MiniProductCard extends ConsumerWidget {
  const MiniProductCard({required this.product, super.key});

  static const width = 148.0;

  static double heightOf(BuildContext context) =>
      width + 20 + MediaQuery.textScalerOf(context).scale(68);

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quantity = ref.watch(
      cartProvider.select((cart) => cart[product.id] ?? 0),
    );
    late BuildContext photo;
    return SizedBox(
      width: width,
      child: Material(
        color: AppColors.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.line),
        ),
        child: PressableScale(
          child: InkWell(
            onTap: () => openProduct(context, photo, product.id),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: width,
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
                      if ((product.stock ?? 0) > 0)
                        Positioned(
                          left: 7,
                          bottom: 7,
                          child: StockBadge(product: product),
                        ),
                      Positioned(
                        right: 7,
                        bottom: 7,
                        child: CardStepper(
                          quantity: quantity,
                          size: 38,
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
                    padding: const EdgeInsets.fromLTRB(10, 6, 10, 7),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body.copyWith(
                            fontSize: 13,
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
                              fontSize: 11,
                              height: 1.2,
                            ),
                          ),
                        const SizedBox(height: 2),
                        Text(
                          formatMoney(product.price),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.price.copyWith(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Yonga suriladigan mahsulotlar qatori.
class MiniProductRow extends StatelessWidget {
  const MiniProductRow({required this.products, super.key});

  final List<Product> products;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MiniProductCard.heightOf(context),
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      itemCount: products.length,
      separatorBuilder: (_, _) => const SizedBox(width: 10),
      itemBuilder: (context, index) =>
          MiniProductCard(product: products[index]),
    ),
  );
}
