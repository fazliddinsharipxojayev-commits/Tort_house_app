import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/motion.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/money.dart';
import '../../data/models/bakery_models.dart';
import '../../data/pairings.dart';
import '../../state/app_providers.dart';
import '../../widgets/app_icons.dart';
import '../../widgets/app_image.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/bottom_sheet_host.dart';
import '../../widgets/cart_actions.dart';
import '../../widgets/common.dart';
import '../../widgets/effects.dart';
import '../../widgets/mini_card.dart';
import '../../widgets/product_card.dart';
import '../../widgets/qty_control.dart';

class ProductScreen extends ConsumerStatefulWidget {
  const ProductScreen({required this.productId, super.key});

  final String productId;

  @override
  ConsumerState<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends ConsumerState<ProductScreen> {
  static const _imageHeight = 340.0;

  final _scroll = ScrollController();
  double _dragOffset = 0;
  bool _isDragging = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = ref.watch(allProductsProvider)[widget.productId];
    if (product == null) {
      return Column(
        children: [
          PageHeader(title: 'Mahsulot', onBack: () => goBack(context)),
          const EmptyState(
            title: 'Mahsulot topilmadi',
            message: 'U menyudan olib tashlangan bo‘lishi mumkin',
          ),
        ],
      );
    }

    final branch = ref.watch(branchProvider);
    final categories = ref.watch(categoriesProvider);
    final quantity = ref.watch(
      cartProvider.select((cart) => cart[product.id] ?? 0),
    );
    final category = categories
        .where((item) => item.id == product.categoryId)
        .firstOrNull;
    final available = product.availableIn(branch?.id);
    final settings = ref.watch(settingsProvider);
    final products = ref.watch(productsProvider);
    final rule = settings.productRecommendations
        .where((item) => item.primaryCategoryIds.contains(product.categoryId))
        .firstOrNull;
    final related = rule == null
        ? pairings(
            products,
            categories,
            withCategories: {product.categoryId},
            except: {product.id},
            drinksFirst: category != null && !isBeverageCategory(category),
            requireImages: true,
          )
        : recommendFromCategories(
            products,
            rule.recommendedCategoryIds,
            except: {product.id},
            requireImages: true,
          );

    return AnimatedSlide(
      offset: Offset(0, _dragOffset / MediaQuery.sizeOf(context).height),
      duration: _isDragging ? Duration.zero : Motion.bottomSheetReverseDuration,
      curve: Motion.ease,
      child: ColoredBox(
        color: AppColors.cream,
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  CustomScrollView(
                    controller: _scroll,
                    slivers: [
                      SliverToBoxAdapter(child: _image(product)),
                      SliverToBoxAdapter(
                        child: _Details(product: product, category: category),
                      ),
                      if (related.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Padding(
                                padding: EdgeInsets.fromLTRB(18, 8, 18, 12),
                                child: Text(
                                  'Birga tanovvul qiling',
                                  style: AppTypography.h1,
                                ),
                              ),
                              MiniProductRow(products: related),
                            ],
                          ),
                        ),
                      const SliverToBoxAdapter(child: SizedBox(height: 28)),
                    ],
                  ),
                  Positioned(
                    left: 14,
                    top: 12,
                    child: CircleIconButton(
                      icon: AppIconKind.back,
                      label: 'Orqaga',
                      elevated: true,
                      onTap: () => goBack(context),
                    ),
                  ),
                  Positioned(
                    right: 14,
                    top: 12,
                    child: _FavouriteCircle(productId: product.id),
                  ),
                ],
              ),
            ),
            BottomActionPanel(
              child: available
                  ? AnimatedSwitcher(
                      duration: Motion.chipSelectionDuration,
                      child: quantity == 0
                          ? _AddRow(product: product)
                          : _InCartRow(product: product, quantity: quantity),
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Sotuvda hozircha mavjud emas',
                            style: AppTypography.bodyStrong,
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          onPressed: () => showBranchPicker(context, ref),
                          child: const Text('Boshqa filial'),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _image(Product product) => GestureDetector(
    key: const ValueKey('product-dismiss-area'),
    onVerticalDragStart: (_) => setState(() => _isDragging = true),
    onVerticalDragUpdate: _updateDrag,
    onVerticalDragEnd: _finishDrag,
    onVerticalDragCancel: _cancelDrag,
    child: PhotoHero(
      productId: product.id,
      image: product.imageKey,
      always: true,
      child: AppImage(
        product.imageKey,
        height: _imageHeight,
        width: double.infinity,
        semanticLabel: product.name,
      ),
    ),
  );

  /// Pastga tortilsa sahifa yopiladi, yuqoriga tortilsa odatdagidek suriladi.
  void _updateDrag(DragUpdateDetails details) {
    final delta = details.delta.dy;
    if (_dragOffset > 0 || (delta > 0 && _scroll.offset <= 0)) {
      setState(() {
        _dragOffset = (_dragOffset + delta).clamp(
          0.0,
          MediaQuery.sizeOf(context).height,
        );
      });
      return;
    }
    _scroll.jumpTo(
      (_scroll.offset - delta).clamp(0.0, _scroll.position.maxScrollExtent),
    );
  }

  void _finishDrag(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (_dragOffset > 120 || (_dragOffset > 0 && velocity > 800)) {
      goBack(context);
      return;
    }
    if (_dragOffset == 0 && velocity < -50) {
      final position = _scroll.position;
      if (position is ScrollPositionWithSingleContext) {
        position.goBallistic(-velocity);
      }
    }
    _cancelDrag();
  }

  void _cancelDrag() => setState(() {
    _dragOffset = 0;
    _isDragging = false;
  });
}

/// Savatda yo‘q: narx va bitta aniq tugma.
class _AddRow extends ConsumerWidget {
  const _AddRow({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    children: [
      Expanded(
        child: Text(
          formatMoney(product.price),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.price.copyWith(fontSize: 21),
        ),
      ),
      const SizedBox(width: 12),
      FilledButton(
        onPressed: () => addProductToCart(context, ref, product.id),
        child: const Text('Savatga qo‘shish'),
      ),
    ],
  );
}

/// Savatda bor: soni shu yerda o‘zgaradi va savatga bir bosishda o‘tiladi.
class _InCartRow extends ConsumerWidget {
  const _InCartRow({required this.product, required this.quantity});

  final Product product;
  final int quantity;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    children: [
      QtyControl(
        quantity: quantity,
        onDecrease: () => changeProductQuantity(context, ref, product.id, -1),
        onIncrease: () => changeProductQuantity(context, ref, product.id, 1),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: FilledButton(
          onPressed: () => context.push('/cart'),
          child: AnimatedMoney(product.price * quantity, prefix: 'Savat · '),
        ),
      ),
    ],
  );
}

class _FavouriteCircle extends ConsumerWidget {
  const _FavouriteCircle({required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favourite = ref.watch(
      favouritesProvider.select((ids) => ids.contains(productId)),
    );
    return Pop(
      trigger: favourite,
      child: CircleIconButton(
        icon: AppIconKind.heart,
        label: favourite ? 'Tanlanganlardan olish' : 'Tanlanganlarga qo‘shish',
        filled: favourite,
        elevated: true,
        onTap: () => toggleFavourite(context, ref, productId),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.product, required this.category});

  final Product product;
  final Category? category;

  static String _sentence(String text) {
    final clean = text.trim();
    return clean.endsWith('.') ? clean : '$clean.';
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(product.name, style: AppTypography.productTitle),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (product.tag case final tag?) ProductTag(tag),
            if (category case final item?) ProductTag(item.name),
          ],
        ),
        if (product.description.trim().isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            product.description,
            style: AppTypography.body.copyWith(fontSize: 15.5, height: 1.5),
          ),
        ],
        if (product.branchStock.isNotEmpty) ...[
          const SizedBox(height: 18),
          _BranchStock(
            product: product,
            preorder: (category?.leadDays ?? 0) > 0,
          ),
        ],
        if (product.ingredients.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          _Fact(label: 'Tarkibi', value: _sentence(product.ingredients)),
        ],
        if (product.allergens.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          _Fact(label: 'Allergenlar', value: _sentence(product.allergens)),
        ],
      ],
    ),
  );
}

/// Har bir filialdagi qoldiq: yo‘q bo‘lsa, mijoz qaysi filialda borligini ko‘radi.
class _BranchStock extends ConsumerWidget {
  const _BranchStock({required this.product, required this.preorder});

  final Product product;
  final bool preorder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(branchProvider.select((branch) => branch?.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Filiallarda hozir', style: AppTypography.caption),
        for (final branch in ref.watch(branchesProvider))
          _row(branch, branch.id == selected),
      ],
    );
  }

  Widget _row(Branch branch, bool selected) {
    final stock = product.branchStock[branch.id] ?? 0;
    final available = product.availableIn(branch.id);
    final text = switch ((available, stock > 0)) {
      (false, _) => 'yo‘q',
      (true, true) => '$stock ta bor',
      (true, false) => preorder ? 'buyurtmaga' : 'bor',
    };
    final style = selected ? AppTypography.bodyStrong : AppTypography.body;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Expanded(child: Text(branch.name, style: style)),
          Text(
            text,
            style: style.copyWith(
              color: available ? AppColors.burgundy : AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppTypography.caption),
      const SizedBox(height: 1),
      Text(
        '${value[0].toUpperCase()}${value.substring(1)}',
        style: AppTypography.body,
      ),
    ],
  );
}
