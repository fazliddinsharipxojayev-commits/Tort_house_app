import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/dimens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/links.dart';
import '../../data/models/bakery_models.dart';
import '../../state/app_providers.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/common.dart';

class PromosScreen extends ConsumerStatefulWidget {
  const PromosScreen({super.key});

  @override
  ConsumerState<PromosScreen> createState() => _PromosScreenState();
}

class _PromosScreenState extends ConsumerState<PromosScreen> {
  static const _site = 'https://tort-house-uz.netlify.app';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(seenPromosProvider.notifier)
          .markAll(ref.read(promosProvider).map((promo) => promo.id));
    });
  }

  @override
  Widget build(BuildContext context) {
    final promos = ref.watch(promosProvider);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppDimens.scrollBottomSpace),
      children: [
        const PageHeader(title: 'Aksiyalar'),
        if (promos.isEmpty)
          const EmptyState(
            title: 'Hozircha aksiya yo‘q',
            message: 'Yangi aksiyalar chiqsa, shu yerda ko‘rasiz',
          ),
        for (final promo in promos)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
            child: _PromoCard(promo: promo, onPressed: () => _run(promo)),
          ),
      ],
    );
  }

  Future<void> _run(Promo promo) async {
    switch (promo.action) {
      case PromoAction.copyCode:
        final code = promo.code;
        if (code == null) return;
        if (promo.discountPercent > 0) {
          ref.read(promoCodeProvider.notifier).set(code);
        }
        final copied = await Links.copy(code);
        if (mounted) {
          AppToast.show(
            context,
            promo.discountPercent > 0
                ? 'Promokod buyurtmangizga qo‘shildi'
                : copied
                ? 'Promokod nusxalandi'
                : 'Promokod: $code',
          );
        }
      case PromoAction.invite:
        const text =
            'Tort House shirinliklarini tatib ko‘r! Menyu va manzillar shu yerda:';
        final opened = await Links.open(
          Uri.parse(
            'https://t.me/share/url?url=${Uri.encodeComponent(_site)}'
            '&text=${Uri.encodeComponent(text)}',
          ),
        );
        if (opened) return;
        final copied = await Links.copy('$text $_site');
        if (mounted) {
          AppToast.show(
            context,
            copied ? 'Taklif matni nusxalandi' : 'Telegram ochilmadi',
          );
        }
      case PromoAction.openCoffee:
        final exists = ref
            .read(visibleCategoriesProvider)
            .any((category) => category.id == 'ich');
        if (exists) {
          unawaited(context.push('/categories/ich'));
        } else {
          context.go('/menu');
        }
      case PromoAction.openMenu:
        context.go('/menu');
    }
  }
}

class _PromoCard extends StatelessWidget {
  const _PromoCard({required this.promo, required this.onPressed});

  final Promo promo;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final dark = promo.style == PromoStyle.burgundy;
    final foreground = dark ? AppColors.card : AppColors.burgundy;
    return Container(
      constraints: const BoxConstraints(minHeight: 130),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: switch (promo.style) {
          PromoStyle.burgundy => AppColors.burgundy,
          PromoStyle.gold => AppColors.gold,
          PromoStyle.sand => AppColors.sand,
        },
        borderRadius: BorderRadius.circular(22),
        image: dark
            ? const DecorationImage(
                image: AssetImage('assets/images/promo_pattern.jpg'),
                fit: BoxFit.cover,
                alignment: Alignment.centerLeft,
              )
            : null,
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            promo.title,
            style: AppTypography.productTitle.copyWith(
              color: foreground,
              fontSize: 23,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            promo.subtitle,
            style: AppTypography.body.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 46),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              backgroundColor: dark ? AppColors.gold : AppColors.burgundy,
              foregroundColor: dark ? AppColors.burgundy : AppColors.card,
            ),
            child: Text(promo.ctaLabel),
          ),
        ],
      ),
    );
  }
}
