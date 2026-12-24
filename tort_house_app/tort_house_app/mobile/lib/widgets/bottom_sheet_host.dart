import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/colors.dart';
import '../core/theme/dimens.dart';
import '../core/theme/motion.dart';
import '../core/theme/typography.dart';
import '../core/utils/dates.dart';
import '../core/utils/links.dart';
import '../core/utils/phone.dart';
import '../data/models/bakery_models.dart';
import '../state/app_providers.dart';
import 'app_icons.dart';
import 'app_toast.dart';

Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final mediaQuery = MediaQuery.of(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: Motion.bottomSheetDuration,
    pageBuilder: (context, _, _) => Padding(
      // Klaviatura ochilganda maydonlar uning ostida qolmasin.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: mediaQuery.size.height * 0.86),
          child: Material(
            color: AppColors.cream,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppDimens.sheetRadius),
            ),
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _SheetHandle(),
                  Flexible(
                    child: SingleChildScrollView(
                      child: SafeArea(
                        top: false,
                        child: Builder(builder: builder),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (context, animation, _, child) {
      final sheetAnimation = CurvedAnimation(
        parent: animation,
        curve: Motion.bottomSheetCurve,
        reverseCurve: Interval(
          1 -
              Motion.bottomSheetReverseDuration.inMilliseconds /
                  Motion.bottomSheetDuration.inMilliseconds,
          1,
          curve: Motion.easeOut,
        ),
      );
      final backdropAnimation = CurvedAnimation(
        parent: animation,
        curve: Interval(
          0,
          Motion.bottomSheetBackdropDuration.inMilliseconds /
              Motion.bottomSheetDuration.inMilliseconds,
          curve: Motion.easeOut,
        ),
        reverseCurve: Interval(
          1 -
              Motion.bottomSheetReverseDuration.inMilliseconds /
                  Motion.bottomSheetDuration.inMilliseconds,
          1,
          curve: Motion.easeOut,
        ),
      );
      return Stack(
        fit: StackFit.expand,
        children: [
          FadeTransition(
            opacity: backdropAnimation,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).pop(),
              child: const ColoredBox(color: Color(0x78000000)),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 1),
                end: Offset.zero,
              ).animate(sheetAnimation),
              child: child,
            ),
          ),
        ],
      );
    },
  );
}

/// Pastga tortib yopish uchun tutqich.
class _SheetHandle extends StatefulWidget {
  const _SheetHandle();

  @override
  State<_SheetHandle> createState() => _SheetHandleState();
}

class _SheetHandleState extends State<_SheetHandle> {
  var _dragged = 0.0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onVerticalDragStart: (_) => _dragged = 0,
    onVerticalDragUpdate: (details) => _dragged += details.delta.dy,
    onVerticalDragEnd: (details) {
      if (_dragged > 40 || (details.primaryVelocity ?? 0) > 500) {
        Navigator.of(context).maybePop();
      }
    },
    child: SizedBox(
      width: double.infinity,
      height: 26,
      child: Center(
        child: Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.gold,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    ),
  );
}

const _sheetPadding = EdgeInsets.fromLTRB(
  AppDimens.pagePadding,
  4,
  AppDimens.pagePadding,
  22,
);

/// Filial tanlangan bo‘lsa `true`. Savatda narsa bo‘lsa, avval ogohlantiradi.
Future<bool> showBranchPicker(
  BuildContext context,
  WidgetRef ref, {
  String? pendingProductId,
}) async {
  final branch = await showAppSheet<Branch>(
    context,
    builder: (_) => const BranchPickerSheet(),
  );
  if (!context.mounted || branch == null) return false;
  return changeBranch(context, ref, branch, pendingProductId: pendingProductId);
}

Future<bool> changeBranch(
  BuildContext context,
  WidgetRef ref,
  Branch branch, {
  String? pendingProductId,
}) async {
  final oldBranch = ref.read(branchProvider);
  final hasCartItems = ref.read(cartProvider).isNotEmpty;
  final changedBranch = oldBranch != null && oldBranch.id != branch.id;

  if (changedBranch && hasCartItems) {
    final confirmed = await showAppSheet<bool>(
      context,
      builder: (context) => _BranchChangeConfirmation(
        onConfirm: () => Navigator.of(context).pop(true),
        onCancel: () => Navigator.of(context).pop(false),
      ),
    );
    if (!context.mounted || confirmed != true) return false;
    ref.read(cartProvider.notifier).clear();
  }

  ref.read(branchProvider.notifier).select(branch);
  // Yangi filialda yo‘q kategoriya tanlangan holda qolmasin.
  final categories = ref.read(visibleCategoriesProvider);
  final selected = ref.read(selectedCategoryProvider);
  if (selected != 'all' && !categories.any((c) => c.id == selected)) {
    ref.read(selectedCategoryProvider.notifier).set('all');
  }

  if (pendingProductId != null) {
    final product = ref.read(allProductsProvider)[pendingProductId];
    if (product == null || !product.availableIn(branch.id)) {
      AppToast.show(context, 'Bu mahsulot ${branch.name} filialida yo‘q');
      return true;
    }
    ref.read(cartProvider.notifier).add(pendingProductId);
    AppToast.show(context, 'Savatga qo\'shildi');
  } else if (changedBranch || oldBranch == null) {
    AppToast.show(context, '${branch.name} filial tanlandi');
  }
  return true;
}

Future<void> showInfoSheet(
  BuildContext context, {
  required String title,
  required String description,
}) => showAppSheet<void>(
  context,
  builder: (context) => _InfoSheet(title: title, description: description),
);

Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String description,
  required String confirmLabel,
  String cancelLabel = 'Qaytarish',
}) async =>
    await showAppSheet<bool>(
      context,
      builder: (context) => _ConfirmSheet(
        title: title,
        description: description,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
      ),
    ) ??
    false;

/// Ism va telefonni saqlash. Soxta SMS kod yo‘q: raqamni filial qo‘ng‘iroqda tasdiqlaydi.
Future<void> showLoginSheet(BuildContext context, WidgetRef ref) async {
  final before = ref.read(customerProvider);
  final customer = await showAppSheet<Customer>(
    context,
    builder: (_) => _CustomerSheet(initial: before),
  );
  if (context.mounted && customer != null) {
    ref.read(customerProvider.notifier).save(customer);
    AppToast.show(
      context,
      before == null ? 'Xush kelibsiz, ${customer.name}!' : 'Saqlandi',
    );
  }
}

/// Telefon, Telegram, Instagram va shikoyatlar boti.
Future<void> showContactSheet(BuildContext context) =>
    showAppSheet<void>(context, builder: (_) => const _ContactSheet());

class BranchPickerSheet extends ConsumerWidget {
  const BranchPickerSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(branchProvider);
    final products = ref.watch(allProductsProvider).values;
    final address = ref.watch(orderMethodProvider) == OrderMethod.delivery
        ? ref.watch(deliveryAddressProvider)
        : null;
    double distance(Branch branch) => address == null
        ? 0
        : branch.distanceTo(address.latitude, address.longitude) ??
              double.infinity;
    // Manzil tanlangan bo‘lsa, eng yaqin filial birinchi turadi.
    final branches = [...ref.watch(branchesProvider)];
    if (address != null) {
      branches.sort((a, b) => distance(a).compareTo(distance(b)));
    }
    final now = tashkentNow();

    return Padding(
      padding: _sheetPadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            selected == null
                ? 'Birinchi filialimizni tanlang'
                : 'Filialni tanlang',
            style: AppTypography.h1,
          ),
          const SizedBox(height: 5),
          Text(
            'Har filialda faqat o‘zida bor mahsulotlar ko‘rinadi',
            style: AppTypography.body.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          for (final branch in branches)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: BranchOption(
                branch: branch,
                selected: branch.id == selected?.id,
                open: branch.isOpenAt(now),
                productCount: products
                    .where((product) => product.availableIn(branch.id))
                    .length,
                distance: address == null
                    ? null
                    : branch.distanceTo(address.latitude, address.longitude),
                onTap: () => Navigator.of(context).pop(branch),
              ),
            ),
        ],
      ),
    );
  }
}

class BranchOption extends StatelessWidget {
  const BranchOption({
    required this.branch,
    required this.selected,
    required this.open,
    required this.productCount,
    required this.distance,
    required this.onTap,
    super.key,
    this.nearest = false,
  });

  final Branch branch;
  final bool selected;
  final bool nearest;
  final bool open;
  final int productCount;
  final double? distance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.selectedOpt : AppColors.card,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: selected || nearest ? AppColors.burgundy : AppColors.line,
        width: selected || nearest ? 1.6 : 1.2,
      ),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: AppColors.sand,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: AppIcon(
                  AppIconKind.store,
                  size: 21,
                  color: AppColors.burgundy,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(branch.label, style: AppTypography.bodyStrong),
                  if (branch.address.isNotEmpty)
                    Text(branch.address, style: AppTypography.caption),
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (nearest) 'Sizga eng yaqini',
                      if (distance != null) formatDistance(distance!),
                      open ? 'Ochiq' : 'Yopiq, ${branch.opensAt} da ochiladi',
                      '$productCount xil mahsulot',
                    ].join(', '),
                    style: AppTypography.caption.copyWith(
                      color: open ? AppColors.success : AppColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AppIcon(
              selected ? AppIconKind.check : AppIconKind.chevronRight,
              size: 20,
              color: selected ? AppColors.burgundy : AppColors.muted,
            ),
          ],
        ),
      ),
    ),
  );
}

String formatDistance(double km) {
  if (km < 1) return '${(km * 1000 / 50).round() * 50} m';
  return '${km.toStringAsFixed(km < 10 ? 1 : 0).replaceAll('.', ',')} km';
}

class _BranchChangeConfirmation extends StatelessWidget {
  const _BranchChangeConfirmation({
    required this.onConfirm,
    required this.onCancel,
  });

  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Padding(
    padding: _sheetPadding,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Agar filialni hozir almashtirsangiz savatdagi tanlanganlar olib tashlanadi',
          style: AppTypography.h1.copyWith(fontSize: 20, height: 1.25),
        ),
        const SizedBox(height: 10),
        Text(
          'chunki bir filialdagi mahsulotlar boshqalarida bo‘lmasligi mumkin',
          style: AppTypography.body.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onCancel,
                child: const Text('Qaytarish'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: onConfirm,
                child: const Text('Tanlash'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({
    required this.title,
    required this.description,
    required this.confirmLabel,
    required this.cancelLabel,
  });

  final String title;
  final String description;
  final String confirmLabel;
  final String cancelLabel;

  @override
  Widget build(BuildContext context) => Padding(
    padding: _sheetPadding,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.h1.copyWith(fontSize: 21)),
        const SizedBox(height: 8),
        Text(
          description,
          style: AppTypography.body.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(cancelLabel),
            ),
          ),
        ),
      ],
    ),
  );
}

class _InfoSheet extends StatelessWidget {
  const _InfoSheet({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Padding(
    padding: _sheetPadding,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.h1),
        const SizedBox(height: 8),
        Text(description, style: AppTypography.body),
        const SizedBox(height: 10),
      ],
    ),
  );
}

class _ContactSheet extends ConsumerWidget {
  const _ContactSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final branch = ref.watch(branchProvider);
    final branches = branch == null ? ref.watch(branchesProvider) : [branch];

    Future<void> run(Future<bool> action) async {
      if (!await action && context.mounted) {
        AppToast.show(context, 'Ochib bo‘lmadi');
      }
    }

    return Padding(
      padding: _sheetPadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Biz bilan bog‘lanish', style: AppTypography.h1),
          const SizedBox(height: 12),
          for (final item in branches)
            if (item.phone.isNotEmpty)
              ContactRow(
                icon: AppIconKind.phone,
                title: formatPhone(item.phone),
                subtitle: '${item.label}, ${item.hours}',
                onTap: () => run(Links.call(item.phone)),
              ),
          ContactRow(
            icon: AppIconKind.send,
            title: 'Telegram',
            subtitle: '@${settings.telegram}',
            onTap: () => run(Links.telegram(settings.telegram)),
          ),
          ContactRow(
            icon: AppIconKind.instagram,
            title: 'Instagram',
            subtitle: '@${settings.instagram}',
            onTap: () => run(Links.instagram(settings.instagram)),
          ),
          ContactRow(
            icon: AppIconKind.chat,
            title: 'Taklif va shikoyatlar',
            subtitle: '@${settings.complaints}',
            onTap: () => run(Links.telegram(settings.complaints)),
          ),
        ],
      ),
    );
  }
}

class ContactRow extends StatelessWidget {
  const ContactRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final AppIconKind icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              AppIcon(icon, size: 21, color: AppColors.burgundy),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTypography.bodyStrong),
                    Text(subtitle, style: AppTypography.caption),
                  ],
                ),
              ),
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

class _CustomerSheet extends StatefulWidget {
  const _CustomerSheet({this.initial});

  final Customer? initial;

  @override
  State<_CustomerSheet> createState() => _CustomerSheetState();
}

class _CustomerSheetState extends State<_CustomerSheet> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _phone = TextEditingController(
    text: phoneFieldText(widget.initial?.phone),
  );
  var _submitted = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _save() {
    final phone = normalizePhone(_phone.text);
    final name = _name.text.trim();
    if (name.length < 2 || phone == null) {
      setState(() => _submitted = true);
      return;
    }
    Navigator.of(context).pop(Customer(name: name, phone: phone));
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: _sheetPadding,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.initial == null ? 'Kirish' : 'Ma’lumotlarim',
          style: AppTypography.h1,
        ),
        const SizedBox(height: 6),
        Text(
          'Buyurtma berganda qayta yozmaysiz, bonus kodingiz ham shu raqamga ochiladi',
          style: AppTypography.body.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 14),
        CustomerFields(
          name: _name,
          phone: _phone,
          showErrors: _submitted,
          onChanged: () => setState(() {}),
          onSubmitted: _save,
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: _save, child: const Text('Saqlash')),
        ),
      ],
    ),
  );
}

/// Ism va telefon maydonlari: profil va rasmiylashtirishda bir xil.
class CustomerFields extends StatelessWidget {
  const CustomerFields({
    required this.name,
    required this.phone,
    required this.showErrors,
    required this.onChanged,
    super.key,
    this.onSubmitted,
  });

  final TextEditingController name;
  final TextEditingController phone;
  final bool showErrors;
  final VoidCallback onChanged;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        key: const ValueKey('customer-name'),
        controller: name,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.givenName],
        maxLength: 60,
        onChanged: (_) => onChanged(),
        decoration: InputDecoration(
          hintText: 'Ismingiz',
          counterText: '',
          errorText: showErrors && name.text.trim().length < 2
              ? 'Ismingizni yozing'
              : null,
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        key: const ValueKey('customer-phone'),
        controller: phone,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.telephoneNumberNational],
        inputFormatters: [PhoneInputFormatter()],
        onChanged: (_) => onChanged(),
        onSubmitted: (_) => onSubmitted?.call(),
        decoration: InputDecoration(
          hintText: '90 123 45 67',
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 14, right: 6),
            child: Text(
              '+998',
              style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          prefixIconConstraints: const BoxConstraints(),
          errorText: showErrors && normalizePhone(phone.text) == null
              ? 'Raqamni to‘liq yozing: 9 ta raqam'
              : null,
        ),
      ),
    ],
  );
}
