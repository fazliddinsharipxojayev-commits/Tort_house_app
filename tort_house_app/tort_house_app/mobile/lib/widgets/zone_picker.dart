import 'package:material_ui/material_ui.dart';

import '../core/theme/colors.dart';
import '../core/theme/dimens.dart';
import '../core/theme/typography.dart';
import '../core/utils/money.dart';
import '../core/utils/search.dart';
import '../data/models/bakery_models.dart';
import 'app_icons.dart';
import 'bottom_sheet_host.dart';
import 'common.dart';

/// Yetkazish joyini tanlash: joylar narxi bo‘yicha guruhlangan.
Future<DeliveryZone?> showZonePicker(
  BuildContext context,
  Branch branch, {
  String? selectedId,
}) => showLocationPicker(context, branch.deliveryZones, selectedId: selectedId);

Future<DeliveryZone?> showLocationPicker(
  BuildContext context,
  List<DeliveryZone> locations, {
  String? selectedId,
}) => showAppSheet<DeliveryZone>(
  context,
  builder: (_) => _ZoneSheet(locations: locations, selectedId: selectedId),
);

class _ZoneSheet extends StatefulWidget {
  const _ZoneSheet({required this.locations, required this.selectedId});

  final List<DeliveryZone> locations;
  final String? selectedId;

  @override
  State<_ZoneSheet> createState() => _ZoneSheetState();
}

class _ZoneSheetState extends State<_ZoneSheet> {
  /// Bundan kam joy bo‘lsa, qidiruv ortiqcha.
  static const _searchFrom = 12;

  var _query = '';
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.selectedId;
  }

  @override
  Widget build(BuildContext context) {
    final zones = widget.locations;
    final groups = <int, List<DeliveryZone>>{};
    for (final zone in zones) {
      if (matchesSearch(_query, [zone.name])) {
        groups.putIfAbsent(zone.fee, () => []).add(zone);
      }
    }
    final fees = groups.keys.toList()..sort();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.pagePadding,
        4,
        AppDimens.pagePadding,
        18,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Qayerga yetkazamiz?', style: AppTypography.h1),
          const SizedBox(height: 5),
          Text(
            'Manzilingiz nomini tanlang, narxi shu joyga qarab belgilanadi',
            style: AppTypography.body.copyWith(color: AppColors.muted),
          ),
          if (zones.length > _searchFrom) ...[
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('zone-search'),
              textInputAction: TextInputAction.search,
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(hintText: 'Joy nomini yozing'),
            ),
          ],
          for (final fee in fees) ...[
            const SizedBox(height: 18),
            Text(
              fee > 0 ? formatMoney(fee) : 'Bepul',
              style: AppTypography.price.copyWith(fontSize: 17),
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final zone in groups[fee]!)
                  ChoicePill(
                    label: zone.name,
                    selected: zone.id == _selectedId,
                    onTap: () => setState(() => _selectedId = zone.id),
                  ),
              ],
            ),
          ],
          if (fees.isEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Ro‘yxatda bunday joy topilmadi',
              style: AppTypography.bodyStrong,
            ),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => showContactSheet(context),
              icon: const AppIcon(
                AppIconKind.phone,
                size: 18,
                color: AppColors.burgundy,
              ),
              label: const Text('Joyingiz yo‘qmi? Bizdan so‘rang'),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed:
                zones.where((zone) => zone.id == _selectedId).firstOrNull ==
                    null
                ? null
                : () => Navigator.of(
                    context,
                  ).pop(zones.where((zone) => zone.id == _selectedId).first),
            child: const Text('Shu manzilni tanlash'),
          ),
        ],
      ),
    );
  }
}

/// Tanlangan joy va narxi. Tanlanmagan bo‘lsa, tanlashga chaqiradi.
class ZoneRow extends StatelessWidget {
  const ZoneRow({required this.zone, required this.onTap, super.key});

  final DeliveryZone? zone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final item = zone;
    return Semantics(
      button: true,
      child: Material(
        color: item == null ? AppColors.warnBg : AppColors.selectedOpt,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
            child: Row(
              children: [
                const AppIcon(
                  AppIconKind.truck,
                  size: 20,
                  color: AppColors.burgundy,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item?.name ?? 'Manzilingiz nomini kiriting',
                    style: AppTypography.body.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (item != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    item.fee > 0 ? formatMoney(item.fee) : 'Bepul',
                    style: AppTypography.price.copyWith(fontSize: 15),
                  ),
                ],
                const SizedBox(width: 6),
                const AppIcon(
                  AppIconKind.chevronRight,
                  size: 18,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
