import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/app_providers.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common.dart';
import '../../widgets/product_card.dart';

class FavouritesScreen extends ConsumerWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(favouritesProvider);
    final branch = ref.watch(branchProvider);
    final saved = [
      for (final product in ref.watch(allProductsProvider).values)
        if (ids.contains(product.id)) product,
    ];
    final here = saved.where((item) => item.availableIn(branch?.id)).toList();
    final missing = saved.length - here.length;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: PageHeader(
            title: 'Tanlanganlar',
            onBack: () => goBack(context),
          ),
        ),
        if (saved.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              title: 'Hali hech narsa yo‘q',
              message:
                  'Yoqqan mahsulotdagi yurakchani bosing, shu yerda turadi',
              actionLabel: 'Menyuga o‘tish',
              onAction: () => context.go('/menu'),
            ),
          ),
        if (missing > 0)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
            sliver: SliverToBoxAdapter(
              child: NoticeBox(
                text:
                    'Yana $missing ta mahsulot ${branch!.label}ida hozir yo‘q',
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
          sliver: SliverProductGrid(products: here),
        ),
      ],
    );
  }
}
