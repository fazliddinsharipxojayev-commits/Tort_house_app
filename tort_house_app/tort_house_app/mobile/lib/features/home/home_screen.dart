import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/dimens.dart';
import '../../core/theme/typography.dart';
import '../../data/cake_gallery.dart';
import '../../data/models/bakery_models.dart' show BakeryOrder, OrderMethod;
import '../../state/app_providers.dart';
import '../../widgets/app_icons.dart';
import '../../widgets/app_image.dart';
import '../../widgets/bottom_sheet_host.dart';
import '../../widgets/chip_slider.dart';
import '../../widgets/common.dart';
import '../../widgets/grid_swap.dart';
import '../../widgets/hero_banner.dart';
import '../../widgets/pressable_scale.dart';
import '../../widgets/product_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banners = ref.watch(bannersProvider);
    final activeOrders = ref.watch(activeOrdersProvider);

    return RefreshIndicator(
      color: AppColors.burgundy,
      backgroundColor: AppColors.card,
      onRefresh: () async {
        await ref.read(catalogProvider.notifier).refresh();
        await ref.read(ordersProvider.notifier).refresh();
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(18, 12, 18, 14),
            sliver: SliverToBoxAdapter(child: _HomeHeader()),
          ),
          if (activeOrders.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
              sliver: SliverToBoxAdapter(
                child: _ActiveOrderStrip(
                  order: activeOrders.first,
                  more: activeOrders.length - 1,
                ),
              ),
            ),
          if (banners.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              sliver: SliverToBoxAdapter(
                child: HeroBanner(
                  banners: banners,
                  onBrowse: () => context.go('/menu'),
                ),
              ),
            ),
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(18, 14, 18, 0),
            sliver: SliverToBoxAdapter(child: _ServiceTiles()),
          ),
          const SliverToBoxAdapter(child: _PopularSection()),
          const SliverToBoxAdapter(child: _CakeStrip()),
          const SliverToBoxAdapter(
            child: SizedBox(height: AppDimens.scrollBottomSpace),
          ),
        ],
      ),
    );
  }
}

class _HomeHeader extends ConsumerWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branch = ref.watch(branchProvider);
    final unseen = ref.watch(unseenPromoCountProvider);
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(
            color: AppColors.burgundy,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Image.asset(
              'assets/images/logo_icon_cream.png',
              width: 28,
              height: 25,
              excludeFromSemantics: true,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Semantics(
            button: true,
            child: PressableScale(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => showBranchPicker(context, ref),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const AppIcon(
                          AppIconKind.pin,
                          size: 13,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'FILIAL',
                          style: AppTypography.label.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 1),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            branch?.label ?? 'Filialni tanlang',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodyStrong.copyWith(
                              color: AppColors.burgundy,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        const AppIcon(
                          AppIconKind.chevronDown,
                          size: 16,
                          strokeWidth: 2.6,
                          color: AppColors.burgundy,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Stack(
          clipBehavior: Clip.none,
          children: [
            CircleIconButton(
              icon: AppIconKind.bell,
              label: unseen > 0 ? 'Aksiyalar, $unseen ta yangi' : 'Aksiyalar',
              onTap: () => context.go('/promos'),
            ),
            if (unseen > 0)
              Positioned(
                top: -1,
                right: -1,
                child: IgnorePointer(
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 19,
                      minHeight: 19,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.burgundy,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$unseen',
                      style: AppTypography.label.copyWith(
                        color: AppColors.card,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ActiveOrderStrip extends StatelessWidget {
  const _ActiveOrderStrip({required this.order, required this.more});

  final BakeryOrder order;
  final int more;

  @override
  Widget build(BuildContext context) => PressableScale(
    child: Material(
      color: AppColors.burgundy,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () =>
            context.push(more > 0 ? '/orders' : '/orders/${order.token}'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
          child: Row(
            children: [
              const AppIcon(
                AppIconKind.receipt,
                size: 22,
                color: AppColors.gold,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.status.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyStrong.copyWith(
                        color: AppColors.card,
                      ),
                    ),
                    Text(
                      more > 0
                          ? '${order.number} va yana $more ta buyurtma'
                          : 'Buyurtma ${order.number}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.gold,
                      ),
                    ),
                  ],
                ),
              ),
              const AppIcon(
                AppIconKind.chevronRight,
                size: 18,
                color: AppColors.gold,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ServiceTiles extends ConsumerWidget {
  const _ServiceTiles();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branch = ref.watch(branchProvider);
    final address = ref.watch(deliveryAddressProvider);
    final deliveryAddress =
        branch?.zone(address?.zoneId)?.name ?? address?.label.trim() ?? '';

    return AspectRatio(
      key: const ValueKey('service-tiles'),
      aspectRatio: 1231 / 645,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final s = constraints.maxWidth / 1231;

          Widget text(
            String value,
            double x,
            double centerY,
            double size,
            double maxWidth, {
            bool title = false,
          }) => Positioned(
            left: x * s,
            top: (centerY - size) * s,
            width: maxWidth * s,
            height: 2 * size * s,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                softWrap: false,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: title ? AppTypography.serif : AppTypography.sans,
                  fontSize: size * s,
                  fontWeight: title ? FontWeight.w700 : FontWeight.w500,
                  color: title
                      ? const Color(0xFF66001E)
                      : const Color(0xFF2A0A12),
                  height: title ? 1.1 : 1.2,
                ),
              ),
            ),
          );

          Widget image(
            String name,
            double x,
            double y,
            double width,
            double height,
          ) => Positioned(
            left: x * s,
            top: y * s,
            width: width * s,
            height: height * s,
            child: Image.asset(
              'assets/tiles/$name.png',
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
          );

          Widget tile({
            required String keyName,
            required String label,
            required double x,
            required double y,
            required double width,
            required double height,
            required Color color,
            required VoidCallback onTap,
            required List<Widget> children,
          }) => Positioned(
            left: x * s,
            top: y * s,
            width: width * s,
            height: height * s,
            child: Semantics(
              key: ValueKey(keyName),
              button: true,
              label: label,
              child: PressableScale(
                onTap: onTap,
                scale: 0.97,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(40 * s),
                  child: ColoredBox(
                    color: color,
                    child: Stack(children: children),
                  ),
                ),
              ),
            ),
          );

          return Stack(
            clipBehavior: Clip.none,
            children: [
              tile(
                keyName: 'service-pickup',
                label: 'Olib ketish',
                x: 0,
                y: 0,
                width: 591,
                height: 308,
                color: const Color(0xFFFED284),
                onTap: () {
                  ref
                      .read(orderMethodProvider.notifier)
                      .setMethod(OrderMethod.pickup);
                  showBranchPicker(context, ref);
                },
                children: [
                  image('tile_shop', 349, 76, 242, 232),
                  text('Olib ketish', 43, 77, 57, 400, title: true),
                  text(branch?.name ?? 'Filialni tanlang', 43, 153, 42, 300),
                ],
              ),
              tile(
                keyName: 'service-custom-cake',
                label: 'Tort buyurtma qilish',
                x: 0,
                y: 336,
                width: 591,
                height: 309,
                color: const Color(0xFFFDE4E5),
                onTap: () => context.push('/custom-cake'),
                children: [
                  image('tile_cake', 369, 98, 222, 211),
                  text('Tort buyurtma', 43, 76, 48, 330, title: true),
                  text('qilish', 43, 124, 48, 330, title: true),
                  text('Telegram orqali', 43, 214, 38, 330),
                ],
              ),
              tile(
                keyName: 'service-delivery',
                label: 'Yetkazib berish',
                x: 619,
                y: 0,
                width: 612,
                height: 645,
                color: const Color(0xFFFED284),
                onTap: () {
                  ref
                      .read(orderMethodProvider.notifier)
                      .setMethod(OrderMethod.delivery);
                  context.push('/address');
                },
                children: [
                  image('tile_car', 70, 184, 542, 461),
                  text('Yetkazib', 44, 84, 64, 520, title: true),
                  text('berish', 44, 154, 64, 520, title: true),
                  text(
                    deliveryAddress.isEmpty
                        ? 'Manzilni tanlang'
                        : deliveryAddress,
                    44,
                    239,
                    42,
                    520,
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PopularSection extends ConsumerWidget {
  const _PopularSection();

  /// Bosh sahifada har bo‘limdan shuncha mahsulot, qolgani bo‘lim sahifasida.
  static const _limit = 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = orderHomeCategories(
      ref.watch(visibleCategoriesProvider),
    );
    final products = ref.watch(productsProvider);
    final wanted = ref.watch(selectedCategoryProvider);
    final category =
        categories.where((item) => item.id == wanted).firstOrNull ??
        categories.firstOrNull;
    final selected = category?.id ?? '';

    var visible = category == null
        ? products.where((product) => product.tag != null).toList()
        : products.where((item) => item.categoryId == category.id).toList();
    // Belgilangan mahsulot bo‘lmasa ham bosh sahifa bo‘sh turmasin.
    if (category == null && visible.isEmpty) {
      visible = products.take(6).toList();
    }
    final hidden = category == null ? 0 : visible.length - _limit;
    void openAll() => category == null
        ? context.go('/menu')
        : context.push('/categories/${category.id}');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        ChipSlider(
          categories: categories,
          selectedId: selected,
          onSelected: (id) =>
              ref.read(selectedCategoryProvider.notifier).set(id),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 10, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  category?.name ?? 'Tavsiya etilganlar',
                  style: AppTypography.h1,
                ),
              ),
              TextButton(onPressed: openAll, child: const Text('Hammasi')),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: visible.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Text(
                    'Bu filialda hozircha mahsulot yo‘q',
                    textAlign: TextAlign.center,
                    style: AppTypography.body.copyWith(color: AppColors.muted),
                  ),
                )
              : GridSwap(
                  categoryId: selected,
                  child: ProductGrid(
                    products: hidden > 0
                        ? visible.take(_limit).toList()
                        : visible,
                  ),
                ),
        ),
        if (hidden > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
            child: OutlinedButton(
              onPressed: openAll,
              child: Text('Yana $hidden ta mahsulot'),
            ),
          ),
      ],
    );
  }
}

/// Haqiqiy buyurtma tortlar: bosilsa, maxsus tort sahifasi shu namuna bilan ochiladi.
class _CakeStrip extends StatelessWidget {
  const _CakeStrip();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 26, 10, 0),
        child: Row(
          children: [
            const Expanded(
              child: Text('Buyurtma tortlarimiz', style: AppTypography.h1),
            ),
            TextButton(
              onPressed: () => context.push('/custom-cake'),
              child: const Text('Hammasi'),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
        child: Text(
          'Yoqqanini tanlang, Telegramda adminga shu rasm bilan yozasiz',
          style: AppTypography.body.copyWith(color: AppColors.muted),
        ),
      ),
      SizedBox(
        height: 196,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          itemCount: 8,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (context, index) {
            final cake = cakeGallery[index];
            return PressableScale(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: GestureDetector(
                  onTap: () => context.push('/custom-cake?cake=${cake.image}'),
                  child: SizedBox(
                    width: 148,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AppImage(cake.asset),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.center,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x0066001E), Color(0xD966001E)],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 12,
                          right: 12,
                          bottom: 11,
                          child: Text(
                            cake.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodyStrong.copyWith(
                              color: AppColors.card,
                              fontSize: 14,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ],
  );
}
