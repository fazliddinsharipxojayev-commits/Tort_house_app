import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/dimens.dart';
import '../../state/app_providers.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/bottom_sheet_host.dart';
import '../../widgets/common.dart';
import '../../widgets/product_card.dart';

class CategoryScreen extends ConsumerWidget {
  const CategoryScreen({required this.categoryId, super.key});

  final String categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref
        .watch(browseCategoriesProvider)
        .where((item) => item.id == categoryId)
        .firstOrNull;
    final branch = ref.watch(branchProvider);
    final products = [
      for (final product in ref.watch(browseProductsProvider))
        if (product.categoryId == categoryId) product,
    ];

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: PageHeader(
            title: category?.name ?? 'Kategoriya',
            onBack: () => goBack(context),
          ),
        ),
        if (products.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              title: category == null
                  ? 'Kategoriya topilmadi'
                  : 'Bu yerda hozircha yo‘q',
              message: branch == null
                  ? 'Boshqa bo‘limlarni ko‘rib chiqing'
                  : '${branch.label}ida bu bo‘lim mahsulotlari hozir yo‘q',
              actionLabel: 'Boshqa filialni tanlash',
              onAction: () => showBranchPicker(context, ref),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            sliver: SliverProductGrid(products: products),
          ),
        const SliverToBoxAdapter(
          child: SizedBox(height: AppDimens.actionScrollBottomSpace),
        ),
      ],
    );
  }
}
