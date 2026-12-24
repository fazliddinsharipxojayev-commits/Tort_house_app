import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/dimens.dart';
import '../../core/theme/motion.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/dates.dart';
import '../../data/location_service.dart';
import '../../data/models/bakery_models.dart';
import '../../state/app_providers.dart';
import '../../widgets/app_icons.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/bottom_sheet_host.dart';
import '../../widgets/effects.dart';

/// Ilova birinchi ochilganda: filial tanlanmaguncha menyu ko‘rsatilmaydi,
/// chunki narx ham, mavjud mahsulotlar ham filialga bog‘liq.
class BranchWelcome extends ConsumerStatefulWidget {
  const BranchWelcome({super.key});

  @override
  ConsumerState<BranchWelcome> createState() => _BranchWelcomeState();
}

class _BranchWelcomeState extends ConsumerState<BranchWelcome> {
  ({double latitude, double longitude})? _place;
  var _locating = false;

  Future<void> _findNearest() async {
    setState(() => _locating = true);
    final result = await ref.read(locationServiceProvider).current();
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (result.problem == null) {
        _place = (latitude: result.latitude!, longitude: result.longitude!);
      }
    });
    if (result.problem != null) {
      AppToast.show(context, 'Joylashuv aniqlanmadi. Ro‘yxatdan tanlang');
    }
  }

  double? _distance(Branch branch) => _place == null
      ? null
      : branch.distanceTo(_place!.latitude, _place!.longitude);

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(allProductsProvider).values;
    final now = tashkentNow();
    final branches = [...ref.watch(branchesProvider)];
    if (_place != null) {
      branches.sort(
        (a, b) => (_distance(a) ?? double.infinity).compareTo(
          _distance(b) ?? double.infinity,
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: AppColors.burgundy,
        child: Column(
          children: [
            const SafeArea(
              bottom: false,
              child: _Entrance(
                from: 0,
                to: 0.45,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 26),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image(
                        image: AssetImage('assets/images/logo_icon_gold.png'),
                        height: 40,
                        excludeFromSemantics: true,
                      ),
                      SizedBox(width: 12),
                      Text('Tort House', style: _brand),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: _Entrance(
                from: 0.2,
                to: 1,
                rise: 0.4,
                child: Material(
                  color: AppColors.cream,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppDimens.sheetRadius),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      AppDimens.pagePadding,
                      26,
                      AppDimens.pagePadding,
                      24 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      Text(
                        'Qaysi filialdan buyurtma qilasiz?',
                        style: AppTypography.h1.copyWith(
                          fontSize: 25,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Har bir filialning o‘z mahsuloti va narxi bor. Keyin bosh sahifada almashtirsangiz ham bo‘ladi.',
                        style: AppTypography.body.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 18),
                      for (final (index, branch) in branches.indexed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: BranchOption(
                            branch: branch,
                            selected: false,
                            nearest: _place != null && index == 0,
                            open: branch.isOpenAt(now),
                            productCount: products
                                .where((item) => item.availableIn(branch.id))
                                .length,
                            distance: _distance(branch),
                            onTap: () => changeBranch(context, ref, branch),
                          ),
                        ),
                      const SizedBox(height: 6),
                      if (_place == null)
                        OutlinedButton.icon(
                          onPressed: _locating ? null : _findNearest,
                          icon: const AppIcon(
                            AppIconKind.pin,
                            size: 18,
                            color: AppColors.burgundy,
                          ),
                          label: Text(
                            _locating
                                ? 'Aniqlanmoqda…'
                                : 'Menga eng yaqinini topish',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ilova birinchi ochilganda bir marta: avval nom, keyin filiallar varag‘i chiqadi.
class _Entrance extends StatelessWidget {
  const _Entrance({
    required this.from,
    required this.to,
    required this.child,
    this.rise = 0,
  });

  final double from;
  final double to;

  /// Varaq o‘z balandligining shuncha qismidan ko‘tariladi.
  final double rise;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: reduceMotion(context) ? 1 : 0, end: 1),
    duration: Motion.welcomeDuration,
    curve: Interval(from, to, curve: Motion.sheet),
    child: child,
    builder: (_, value, child) => Opacity(
      opacity: (value * 1.6).clamp(0.0, 1.0),
      child: FractionalTranslation(
        translation: Offset(0, rise * (1 - value)),
        child: child,
      ),
    ),
  );
}

const _brand = TextStyle(
  fontFamily: 'Fraunces',
  fontSize: 28,
  fontWeight: FontWeight.w700,
  color: AppColors.gold,
  height: 1.1,
);
