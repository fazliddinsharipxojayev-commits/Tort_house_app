import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/dimens.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/phone.dart';
import '../../state/app_providers.dart';
import '../../widgets/app_icons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/bottom_sheet_host.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customer = ref.watch(customerProvider);
    final orders = ref.watch(ordersProvider);
    final active = ref.watch(activeOrdersProvider).length;
    final favourites = ref.watch(favouritesProvider).length;
    final addresses = ref.watch(addressesProvider);
    final branch = ref.watch(branchProvider);
    final settings = ref.watch(settingsProvider);
    final selectedAddress = addresses.firstOrNull;
    final zone = selectedAddress == null
        ? null
        : (settings.deliveryLocations.isNotEmpty
                  ? settings.deliveryLocations
                  : branch?.deliveryZones ?? const [])
              .where((item) => item.id == selectedAddress.zoneId)
              .firstOrNull;
    final addressSummary = selectedAddress == null
        ? null
        : '${zone == null ? '' : '${zone.name} · '}${selectedAddress.label}\n'
              '${selectedAddress.latitude.toStringAsFixed(5)}, '
              '${selectedAddress.longitude.toStringAsFixed(5)}';

    return ListView(
      padding: const EdgeInsets.only(bottom: AppDimens.scrollBottomSpace),
      children: [
        const PageHeader(title: 'Profil'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.sand,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: AppColors.burgundy,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Image.asset(
                          'assets/images/logo_icon_cream.png',
                          width: 34.7,
                          height: 30.3,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customer?.name ?? 'Hisobingizga kiring',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.h2,
                          ),
                          Text(
                            customer == null
                                ? 'Ism va telefon raqam yetarli'
                                : formatPhone(customer.phone),
                            style: AppTypography.caption.copyWith(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    if (customer != null)
                      IconButton(
                        tooltip: 'Tahrirlash',
                        onPressed: () => showLoginSheet(context, ref),
                        icon: const AppIcon(
                          AppIconKind.edit,
                          size: 20,
                          color: AppColors.burgundy,
                        ),
                      ),
                  ],
                ),
                if (customer == null) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => showLoginSheet(context, ref),
                      child: const Text('Telefon raqam bilan kirish'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
          child: Material(
            color: AppColors.card,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.line),
            ),
            child: Column(
              children: [
                _MenuItem(
                  icon: AppIconKind.receipt,
                  title: 'Mening buyurtmalarim',
                  value: active > 0
                      ? '$active ta yo‘lda'
                      : orders.isEmpty
                      ? null
                      : '${orders.length} ta',
                  onTap: () => context.push('/orders'),
                ),
                _MenuItem(
                  icon: AppIconKind.heart,
                  title: 'Tanlanganlar',
                  value: favourites == 0 ? null : '$favourites ta',
                  onTap: () => context.push('/favourites'),
                ),
                _MenuItem(
                  icon: AppIconKind.pin,
                  title: 'Mening manzillarim',
                  value: addresses.isEmpty ? null : '${addresses.length} ta',
                  subtitle: addressSummary,
                  onTap: () => context.push('/addresses'),
                ),
                _MenuItem(
                  icon: AppIconKind.store,
                  title: 'Filiallar',
                  value: branch?.name,
                  onTap: () => showBranchPicker(context, ref),
                ),
                _MenuItem(
                  icon: AppIconKind.chat,
                  title: 'Biz bilan bog‘lanish',
                  onTap: () => showContactSheet(context),
                ),
                _MenuItem(
                  icon: AppIconKind.info,
                  title: 'Kompaniya haqida',
                  last: customer == null,
                  onTap: () => showInfoSheet(
                    context,
                    title: 'Tort House',
                    description:
                        'Mehr bilan pishirilgan tortlar va shirinliklar. '
                        'Namangan viloyatida ${ref.read(branchesProvider).length} ta filial: '
                        '${ref.read(branchesProvider).map((b) => b.name).join(', ')}.',
                  ),
                ),
                if (customer != null)
                  _MenuItem(
                    icon: AppIconKind.logout,
                    title: 'Chiqish',
                    last: true,
                    onTap: () async {
                      final confirmed = await showConfirmSheet(
                        context,
                        title: 'Hisobdan chiqasizmi?',
                        description:
                            'Ism va telefon shu telefondan o‘chadi, buyurtmalar tarixi qoladi',
                        confirmLabel: 'Chiqish',
                      );
                      if (!confirmed || !context.mounted) return;
                      ref.read(customerProvider.notifier).signOut();
                      AppToast.show(context, 'Hisobdan chiqdingiz');
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.value,
    this.subtitle,
    this.last = false,
  });

  final AppIconKind icon;
  final String title;
  final String? value;
  final String? subtitle;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 56),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: last
          ? null
          : const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
      child: Row(
        children: [
          AppIcon(icon, size: 21, color: AppColors.burgundy),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle case final text?) ...[
                  Text(
                    text.split('\n').first,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(fontSize: 11),
                  ),
                  Text(
                    text.split('\n').last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (value case final text?) ...[
            Text(text, style: AppTypography.caption.copyWith(fontSize: 13)),
            const SizedBox(width: 8),
          ],
          const AppIcon(
            AppIconKind.chevronRight,
            size: 17,
            color: AppColors.muted,
          ),
        ],
      ),
    ),
  );
}
