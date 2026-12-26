import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../data/models/bakery_models.dart';
import '../../state/app_providers.dart';
import '../../widgets/app_icons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/common.dart';

class SavedAddressesScreen extends ConsumerWidget {
  const SavedAddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = ref.watch(addressesProvider);
    final branch = ref.watch(branchProvider);
    final settings = ref.watch(settingsProvider);
    final zones = settings.deliveryLocations.isNotEmpty
        ? settings.deliveryLocations
        : branch?.deliveryZones ?? const <DeliveryZone>[];
    return Column(
      children: [
        PageHeader(title: 'Manzillarim', onBack: () => goBack(context)),
        Expanded(
          child: addresses.isEmpty
              ? EmptyState(
                  title: 'Manzil hali yo‘q',
                  message:
                      'Uyingizni kartada bir marta belgilang, keyin qayta kiritmaysiz',
                  actionLabel: 'Kartadan tanlash',
                  onAction: () => context.push('/address?new=1'),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                  itemCount: addresses.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => AddressTile(
                    address: addresses[index],
                    zoneName: zones
                        .where((zone) => zone.id == addresses[index].zoneId)
                        .firstOrNull
                        ?.name,
                    selected: index == 0,
                    onTap: () {
                      ref
                          .read(addressesProvider.notifier)
                          .select(addresses[index]);
                      AppToast.show(context, 'Shu manzil tanlandi');
                    },
                    onDelete: () => ref
                        .read(addressesProvider.notifier)
                        .remove(addresses[index]),
                  ),
                ),
        ),
        if (addresses.isNotEmpty)
          BottomActionPanel(
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => context.push('/address?new=1'),
                child: const Text('Kartadan yangi manzil qo‘shish'),
              ),
            ),
          ),
      ],
    );
  }
}

class AddressTile extends StatelessWidget {
  const AddressTile({
    required this.address,
    required this.selected,
    required this.onTap,
    super.key,
    this.zoneName,
    this.onDelete,
  });

  final DeliveryAddress address;
  final bool selected;
  final VoidCallback onTap;
  final String? zoneName;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.selectedOpt : AppColors.card,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: selected ? AppColors.burgundy : AppColors.line,
        width: selected ? 1.6 : 1.2,
      ),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        child: Row(
          children: [
            const AppIcon(AppIconKind.pin, size: 21, color: AppColors.burgundy),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    zoneName == null
                        ? address.label
                        : '$zoneName · ${address.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyStrong,
                  ),
                  Text(
                    '${address.latitude.toStringAsFixed(5)}, '
                    '${address.longitude.toStringAsFixed(5)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                  if (address.note.isNotEmpty)
                    Text(
                      address.note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption,
                    ),
                ],
              ),
            ),
            if (onDelete != null)
              IconButton(
                tooltip: 'O‘chirish',
                onPressed: onDelete,
                icon: const AppIcon(
                  AppIconKind.trash,
                  size: 19,
                  color: AppColors.muted,
                ),
              )
            else
              const SizedBox(width: 8, height: 44),
          ],
        ),
      ),
    ),
  );
}
