import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/dimens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/search.dart';
import '../../state/app_providers.dart';
import '../../widgets/app_icons.dart';
import '../../widgets/bottom_sheet_host.dart';
import '../../widgets/category_card.dart';
import '../../widgets/common.dart';
import '../../widgets/product_card.dart';

class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(searchQueryProvider);
    final searching = searchKey(query).isNotEmpty;
    final categories = ref.watch(visibleCategoriesProvider);
    final products = ref.watch(productsProvider);
    final names = {for (final item in categories) item.id: item.name};
    final matches = searching
        ? products
              .where(
                (product) => matchesSearch(query, [
                  product.name,
                  product.description,
                  names[product.categoryId] ?? '',
                ]),
              )
              .toList()
        : const <Never>[];

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
          sliver: SliverToBoxAdapter(
            child: _SearchField(
              query: query,
              onChanged: (value) =>
                  ref.read(searchQueryProvider.notifier).set(value),
            ),
          ),
        ),
        const SliverPadding(
          padding: EdgeInsets.fromLTRB(18, 0, 18, 16),
          sliver: SliverToBoxAdapter(child: _BranchLine()),
        ),
        if (searching && matches.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              title: 'Hech narsa topilmadi',
              message:
                  'Boshqa so‘z bilan qidiring yoki maxsus tort buyurtma qiling',
              actionLabel: 'Maxsus tort buyurtma qilish',
              onAction: () => context.push('/custom-cake'),
            ),
          )
        else if (searching)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            sliver: SliverProductGrid(products: matches),
          )
        else ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  const Expanded(child: Text('Menyu', style: AppTypography.h1)),
                  Text(
                    '${categories.length} kategoriya',
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ),
          ),
          if (products.isEmpty)
            const SliverToBoxAdapter(
              child: EmptyState(
                title: 'Hozircha bo‘sh',
                message: 'Bu filialda hozir mahsulot yo‘q. Boshqasini tanlang.',
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            sliver: SliverGrid.builder(
              itemCount: categories.length,
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 280,
                crossAxisSpacing: AppDimens.gridGap,
                mainAxisSpacing: AppDimens.gridGap,
                mainAxisExtent: 88 + MediaQuery.textScalerOf(context).scale(44),
              ),
              itemBuilder: (context, index) => CategoryCard(
                category: categories[index],
                index: index,
                productCount: products
                    .where((p) => p.categoryId == categories[index].id)
                    .length,
              ),
            ),
          ),
        ],
        const SliverToBoxAdapter(
          child: SizedBox(height: AppDimens.actionScrollBottomSpace),
        ),
      ],
    );
  }
}

/// Qaysi filial menyusi ko‘rinayotganini aytadi va almashtirishga beradi.
class _BranchLine extends ConsumerWidget {
  const _BranchLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branch = ref.watch(branchProvider);
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => showBranchPicker(context, ref),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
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
                  branch == null
                      ? 'Filialni tanlang, faqat bor mahsulotlar ko‘rinadi'
                      : '${branch.label}ida bor mahsulotlar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    fontSize: 13,
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                branch == null ? 'Tanlash' : 'O‘zgartirish',
                style: AppTypography.caption.copyWith(
                  fontSize: 13,
                  color: AppColors.burgundy,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatefulWidget {
  const _SearchField({required this.query, required this.onChanged});

  final String query;
  final ValueChanged<String> onChanged;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  late final _controller = TextEditingController(text: widget.query);

  @override
  void didUpdateWidget(covariant _SearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.query,
        selection: TextSelection.collapsed(offset: widget.query.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: color, width: 1.3),
  );

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    onChanged: widget.onChanged,
    textInputAction: TextInputAction.search,
    autocorrect: false,
    decoration: InputDecoration(
      hintText: 'Tort, desert yoki ichimlik izlash',
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      enabledBorder: _border(AppColors.line),
      focusedBorder: _border(AppColors.burgundy),
      prefixIcon: const Padding(
        padding: EdgeInsets.only(left: 16, right: 10),
        child: AppIcon(AppIconKind.search, size: 21, color: AppColors.muted),
      ),
      prefixIconConstraints: const BoxConstraints(),
      suffixIcon: widget.query.isEmpty
          ? null
          : IconButton(
              tooltip: 'Tozalash',
              onPressed: () {
                _controller.clear();
                widget.onChanged('');
              },
              icon: const AppIcon(
                AppIconKind.close,
                size: 18,
                color: AppColors.muted,
              ),
            ),
    ),
  );
}
