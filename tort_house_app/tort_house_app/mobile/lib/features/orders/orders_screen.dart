import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../data/models/bakery_models.dart';
import '../../state/app_providers.dart';
import '../../widgets/app_icons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(ordersProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(ordersProvider);
    return Column(
      children: [
        PageHeader(
          title: 'Mening buyurtmalarim',
          onBack: () => goBack(context),
        ),
        Expanded(
          child: orders.isEmpty
              ? EmptyState(
                  title: 'Hozircha buyurtma yo‘q',
                  message: 'Birinchi buyurtmangiz shu yerda ko‘rinadi',
                  actionLabel: 'Menyuga o‘tish',
                  onAction: () => context.go('/menu'),
                )
              : RefreshIndicator(
                  color: AppColors.burgundy,
                  onRefresh: () => ref.read(ordersProvider.notifier).refresh(),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _OrderTile(orders[index]),
                  ),
                ),
        ),
      ],
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile(this.order);

  final BakeryOrder order;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (order.status) {
      OrderStatus.delivered => (AppColors.successBg, AppColors.success),
      OrderStatus.cancelled => (AppColors.dangerBg, AppColors.danger),
      _ => (AppColors.sand, AppColors.burgundy),
    };
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/orders/${order.token}'),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(order.number, style: AppTypography.bodyStrong),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      formatMoment(order.createdAt),
                      style: AppTypography.caption,
                    ),
                  ),
                  const AppIcon(
                    AppIconKind.chevronRight,
                    size: 17,
                    color: AppColors.muted,
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                [
                  for (final line in order.lines)
                    line.quantity == 1
                        ? line.name
                        : '${line.name} ${line.quantity} ta',
                ].join(', '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body,
              ),
              const SizedBox(height: 11),
              Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: background,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        order.status.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(formatMoney(order.total), style: AppTypography.price),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
