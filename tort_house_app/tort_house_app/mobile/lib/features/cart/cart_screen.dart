import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/dimens.dart';
import '../../core/theme/typography.dart';
import '../../state/app_providers.dart';
import '../../widgets/app_icons.dart';
import '../../widgets/app_image.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/bottom_sheet_host.dart';
import '../../widgets/cart_actions.dart';
import '../../widgets/common.dart';
import '../../widgets/effects.dart';
import '../../widgets/qty_control.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartSummaryProvider);
    if (cart.lines.isEmpty) return const _EmptyCart();

    final branch = ref.watch(branchProvider);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: PageHeader(
            title: 'Savat',
            onBack: () => goBack(context),
            trailing: TextButton(
              onPressed: () async {
                final confirmed = await showConfirmSheet(
                  context,
                  title: 'Savatni tozalaysizmi?',
                  description: 'Tanlangan hamma mahsulot olib tashlanadi',
                  confirmLabel: 'Tozalash',
                );
                if (confirmed) ref.read(cartProvider.notifier).clear();
              },
              child: const Text('Tozalash'),
            ),
          ),
        ),
        if (branch != null)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  const AppIcon(
                    AppIconKind.store,
                    size: 17,
                    color: AppColors.burgundy,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      branch.address.isEmpty
                          ? branch.label
                          : '${branch.label}, ${branch.address}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          sliver: SliverList.separated(
            itemCount: cart.lines.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) => _CartLineTile(cart.lines[index]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              children: [
                if (cart.missing.isNotEmpty) ...[
                  const NoticeBox(
                    background: AppColors.dangerBg,
                    color: AppColors.danger,
                    text:
                        'Belgilangan mahsulot bu filialda hozir yo‘q, buyurtmaga qo‘shilmaydi',
                  ),
                  const SizedBox(height: 10),
                ],
                SurfaceBox(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Mahsulotlar, ${cart.count} ta',
                          style: AppTypography.body,
                        ),
                      ),
                      AnimatedMoney(
                        cart.itemsTotal,
                        style: AppTypography.price,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: AppDimens.actionScrollBottomSpace),
        ),
      ],
    );
  }
}

class _CartLineTile extends ConsumerWidget {
  const _CartLineTile(this.line);

  final CartLine line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = line.product;
    final cart = ref.read(cartProvider.notifier);
    late BuildContext photo;
    return SurfaceBox(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => openProduct(context, photo, product.id),
              child: Row(
                children: [
                  Opacity(
                    opacity: line.available ? 1 : 0.45,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: PhotoHero(
                        productId: product.id,
                        image: product.imageKey,
                        child: Builder(
                          builder: (context) {
                            photo = context;
                            return AppImage(
                              product.imageKey,
                              width: 76,
                              height: 76,
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (line.available)
                          AnimatedMoney(line.total, style: AppTypography.price)
                        else
                          Text(
                            'Bu filialda hozir yo‘q',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (line.available)
            QtyControl(
              quantity: line.quantity,
              small: true,
              canIncrease:
                  product.stock == null || line.quantity < product.stock!,
              onDecrease: () => cart.remove(product.id),
              onIncrease: () => cart.add(product.id),
            )
          else
            CircleIconButton(
              icon: AppIconKind.trash,
              label: 'Olib tashlash',
              iconSize: 19,
              onTap: () => cart.removeLine(product.id),
            ),
        ],
      ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      const SliverToBoxAdapter(child: PageHeader(title: 'Savat')),
      SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 110),
          child: EmptyState(
            title: 'Savat bo‘sh',
            message: 'Mazali narsalarni qo‘shing',
            actionLabel: 'Menyuga o‘tish',
            onAction: () => context.go('/menu'),
          ),
        ),
      ),
    ],
  );
}
