import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/colors.dart';
import '../core/theme/dimens.dart';
import '../core/theme/motion.dart';
import '../core/theme/typography.dart';
import '../features/welcome/branch_welcome.dart';
import '../state/app_providers.dart';
import 'app_icons.dart';
import 'app_image.dart';
import 'common.dart';
import 'effects.dart';
import 'pill_nav.dart';
import 'pressable_scale.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.location, required this.child, super.key});

  final String location;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  late final Timer _refresh;

  @override
  void initState() {
    super.initState();
    // Ilova ochiq turganda ham filialdagi qoldiq yangilanib turadi.
    _refresh = Timer.periodic(const Duration(minutes: 1), (_) {
      final state = WidgetsBinding.instance.lifecycleState;
      if (state == null || state == AppLifecycleState.resumed) {
        ref.read(catalogProvider.notifier).refreshIfStale();
      }
    });
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(ordersProvider.notifier).refresh());
    });
  }

  @override
  void dispose() {
    _refresh.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    ref.read(catalogProvider.notifier).refreshIfStale();
    unawaited(ref.read(ordersProvider.notifier).refresh());
  }

  /// Pastki menyu faqat asosiy bo‘limlarda: mahsulot, karta va
  /// rasmiylashtirish sahifalarida o‘zining pastki tugmasi bor.
  static bool _showsNav(String path) =>
      const {'/', '/menu', '/cart', '/promos', '/profile'}.contains(path) ||
      path.startsWith('/categories/');

  @override
  Widget build(BuildContext context) {
    final location = widget.location;
    final showNav = _showsNav(location);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    // Filialsiz menyu yo‘q. Ro‘yxat hali yuklanmagan bo‘lsa, ilova to‘silmaydi.
    final choosing =
        ref.watch(branchProvider.select((branch) => branch == null)) &&
        ref.watch(branchesProvider.select((all) => all.isNotEmpty));

    return PopScope(
      // Telefonning «orqaga» tugmasi boshqa bo‘limdan avval bosh sahifaga qaytaradi.
      canPop: location == '/',
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/');
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          Offstage(
            offstage: choosing,
            child: TickerMode(
              enabled: !choosing,
              child: Scaffold(
                backgroundColor: AppColors.cream,
                extendBody: true,
                body: SafeArea(bottom: false, child: widget.child),
                bottomNavigationBar: !showNav || keyboardOpen
                    ? null
                    : SafeArea(
                        top: false,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (location == '/cart') const CartActionBar(),
                            if (location == '/menu' ||
                                location.startsWith('/categories/'))
                              const FloatingCartBar(),
                            PillNav(location: location),
                          ],
                        ),
                      ),
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: Duration.zero,
            reverseDuration: Motion.routeDuration,
            child: choosing ? const BranchWelcome() : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class CartActionBar extends ConsumerWidget {
  const CartActionBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartSummaryProvider);

    return SlideInBar(
      visible: !cart.isEmpty,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => context.push('/checkout'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              elevation: 6,
              shadowColor: const Color(0x5566001E),
            ),
            child: AnimatedMoney(
              cart.itemsTotal,
              prefix: 'Rasmiylashtirish · ',
            ),
          ),
        ),
      ),
    );
  }
}

/// Menyuda savatga tushgan mahsulotlar rasmi va summasi bilan turadigan panel.
class FloatingCartBar extends ConsumerWidget {
  const FloatingCartBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartSummaryProvider);
    final thumbs = cart.orderable.take(3).toList();
    const size = 38.0;
    const step = 24.0;

    return SlideInBar(
      visible: !cart.isEmpty,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: PressableScale(
          child: Material(
            color: AppColors.burgundy,
            borderRadius: BorderRadius.circular(20),
            elevation: 8,
            shadowColor: const Color(0x6666001E),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => context.push('/cart'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 9, 16, 9),
                child: Row(
                  children: [
                    SizedBox(
                      width: thumbs.isEmpty
                          ? 0
                          : size + step * (thumbs.length - 1),
                      height: size,
                      child: Stack(
                        children: [
                          for (var i = thumbs.length - 1; i >= 0; i--)
                            Positioned(
                              left: i * step,
                              child: Container(
                                width: size,
                                height: size,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.burgundy,
                                    width: 2,
                                  ),
                                ),
                                child: ClipOval(
                                  child: AppImage(thumbs[i].product.imageKey),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Savat, ${cart.count} ta',
                        style: AppTypography.bodyStrong.copyWith(
                          color: AppColors.card,
                        ),
                      ),
                    ),
                    AnimatedMoney(
                      cart.itemsTotal,
                      style: AppTypography.bodyStrong.copyWith(
                        color: AppColors.gold,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PageHeader extends StatelessWidget {
  const PageHeader({
    required this.title,
    super.key,
    this.onBack,
    this.trailing,
  });

  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppDimens.pagePadding,
      12,
      AppDimens.pagePadding,
      12,
    ),
    child: Row(
      children: [
        if (onBack != null) ...[
          CircleIconButton(
            icon: AppIconKind.back,
            label: 'Orqaga',
            onTap: onBack,
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.h1,
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Orqaga: oldingi sahifa bo‘lmasa, bosh sahifaga.
void goBack(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/');
  }
}
