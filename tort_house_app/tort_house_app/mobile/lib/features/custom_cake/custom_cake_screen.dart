import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/links.dart';
import '../../core/utils/money.dart';
import '../../core/utils/order_text.dart';
import '../../core/utils/phone.dart';
import '../../data/models/bakery_models.dart';
import '../../state/app_providers.dart';
import '../../widgets/app_icons.dart';
import '../../widgets/app_image.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/bottom_sheet_host.dart';
import '../../widgets/calendar_sheet.dart';
import '../../widgets/chip_slider.dart';
import '../../widgets/common.dart';

/// Maxsus tort: mijoz namuna va istaklarini belgilaydi, tayyor xabar
/// Telegramda adminga ochiladi.
class CustomCakeScreen extends ConsumerStatefulWidget {
  const CustomCakeScreen({super.key, this.initialCake});

  final String? initialCake;

  @override
  ConsumerState<CustomCakeScreen> createState() => _CustomCakeScreenState();
}

class _CustomCakeScreenState extends ConsumerState<CustomCakeScreen> {
  static const _tileWidth = 166.0;
  static const _minimumLead = Duration(hours: 24);

  final _inscription = TextEditingController();
  final _wishes = TextEditingController();
  String? _selectedProductId;
  String? _categoryId;
  DateTime? _date;
  String? _time;

  @override
  void initState() {
    super.initState();
    _selectedProductId = ref
        .read(allProductsProvider)
        .values
        .where((product) => product.imageKey == widget.initialCake)
        .firstOrNull
        ?.id;
    final firstReady = _firstReadyMoment(ref.read(branchProvider));
    _date = dateOnly(firstReady);
    _time = _cakeTimes(_date!, ref.read(branchProvider)).firstOrNull;
  }

  @override
  void dispose() {
    _inscription.dispose();
    _wishes.dispose();
    super.dispose();
  }

  String _message() {
    final product = _selectedProductId == null
        ? null
        : ref.read(allProductsProvider)[_selectedProductId];
    final branch = ref.read(branchProvider);
    final date = _date ?? dateOnly(_firstReadyMoment(branch));
    final times = _cakeTimes(date, branch);
    return customCakeMessage(
      sample: product?.name,
      branch: branch?.name,
      date: date,
      time: times.contains(_time) ? _time : times.firstOrNull,
      inscription: _inscription.text,
      wishes: _wishes.text,
      customer: ref.read(customerProvider),
    );
  }

  Future<void> _write() async {
    FocusScope.of(context).unfocus();
    if (!ref.read(settingsProvider).cakeOrdersEnabled) return;
    final message = _message();
    final username = ref.read(settingsProvider).telegram;
    if (await Links.telegram(username, text: message)) return;
    await Links.copy(message);
    if (!mounted) return;
    AppToast.show(context, 'Telegram ochilmadi, xabar nusxalandi: @$username');
  }

  Future<void> _call(String phone) async {
    if (await Links.call(phone)) return;
    await Links.copy(phone);
    if (mounted) AppToast.show(context, 'Raqam nusxalandi');
  }

  Future<void> _pickDate() async {
    final first = dateOnly(_firstReadyMoment(ref.read(branchProvider)));
    final picked = await showCalendarSheet(
      context,
      title: 'Tort qaysi kunga kerak?',
      first: first,
      last: addDays(first, 180),
      selected: _date,
    );
    if (picked != null && mounted) {
      setState(() {
        _date = picked;
        _time = _cakeTimes(picked, ref.read(branchProvider)).firstOrNull;
      });
    }
  }

  DateTime _firstReadyMoment(Branch? branch) {
    final earliest = tashkentNow().add(_minimumLead);
    final opening = branch?.openMinutes ?? 0;
    final closing = branch?.closeMinutes ?? 24 * 60;
    final minute = earliest.hour * 60 + earliest.minute;
    final roundedMinute =
        ((minute > opening ? minute : opening) + 59) ~/ 60 * 60;
    if (roundedMinute >= closing) {
      final nextDay = addDays(dateOnly(earliest), 1);
      return DateTime(
        nextDay.year,
        nextDay.month,
        nextDay.day,
        opening ~/ 60,
        opening % 60,
      );
    }
    if (minute < opening) {
      return DateTime(
        earliest.year,
        earliest.month,
        earliest.day,
        opening ~/ 60,
        opening % 60,
      );
    }
    return DateTime(
      earliest.year,
      earliest.month,
      earliest.day,
      roundedMinute ~/ 60,
    );
  }

  List<String> _cakeTimes(DateTime day, Branch? branch) {
    final firstReady = _firstReadyMoment(branch);
    final sameDay = dateOnly(day) == dateOnly(firstReady);
    final firstMinute = sameDay
        ? firstReady.hour * 60 + firstReady.minute
        : branch?.openMinutes ?? 0;
    final opening = branch?.openMinutes ?? 0;
    final closing = branch?.closeMinutes ?? 24 * 60;
    final firstHour =
        ((firstMinute > opening ? firstMinute : opening) + 59) ~/ 60 * 60;
    return [
      for (var minutes = firstHour; minutes < closing; minutes += 60)
        '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
            '${(minutes % 60).toString().padLeft(2, '0')}',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final branch = ref.watch(branchProvider);
    if (!settings.cakeOrdersEnabled) {
      return Column(
        children: [
          PageHeader(
            title: 'Tort buyurtma qilish',
            onBack: () => goBack(context),
          ),
          const Expanded(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Hozircha ilovadan buyurtma qilish ishlamayapti, tez orada ishga tushadi!',
                  textAlign: TextAlign.center,
                  style: AppTypography.h2,
                ),
              ),
            ),
          ),
        ],
      );
    }
    final categories = ref.watch(categoriesProvider);
    final categoriesById = {for (final item in categories) item.id: item};
    final cakeCategories = [
      for (final id in settings.cakeOrderCategoryIds) ?categoriesById[id],
    ];
    final selectedCategory =
        cakeCategories.where((item) => item.id == _categoryId).firstOrNull ??
        cakeCategories.firstOrNull;
    final cakeProducts = selectedCategory == null
        ? const <Product>[]
        : ref
              .watch(allProductsProvider)
              .values
              .where((product) => product.categoryId == selectedCategory.id)
              .toList();
    final selectedDate = _date ?? dateOnly(_firstReadyMoment(branch));
    final availableTimes = _cakeTimes(selectedDate, branch);
    final selectedTime = availableTimes.contains(_time)
        ? _time
        : availableTimes.firstOrNull;

    return Column(
      children: [
        Expanded(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              PageHeader(
                title: 'Tort buyurtma qilish',
                onBack: () => goBack(context),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(
                  'Yoqqan namunani belgilang yoki tasavvuringizni yozing. '
                  'Xabar Telegramda adminga tayyor holda ochiladi, narxini u aytadi.',
                  style: AppTypography.body.copyWith(fontSize: 15),
                ),
              ),
              if (cakeCategories.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: SectionTitle('Tortlar'),
                ),
                const SizedBox(height: 10),
                ChipSlider(
                  categories: cakeCategories,
                  selectedId: selectedCategory!.id,
                  onSelected: (id) => setState(() {
                    _categoryId = id;
                    _selectedProductId = null;
                  }),
                ),
                if (cakeProducts.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: _cakeProductRail(cakeProducts),
                  )
                else
                  const Padding(
                    padding: EdgeInsets.fromLTRB(18, 14, 18, 0),
                    child: Text('Bu kategoriyada hozircha mahsulot yo‘q'),
                  ),
              ],
              _label('Qaysi kunga'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: _FieldButton(
                  icon: AppIconKind.clock,
                  text:
                      '${formatDayLong(selectedDate)}${selectedTime == null ? '' : ', $selectedTime'}',
                  muted: false,
                  onTap: _pickDate,
                ),
              ),
              if (availableTimes.isNotEmpty) ...[
                _label('Qaysi vaqtda'),
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    itemCount: availableTimes.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final time = availableTimes[index];
                      return ChoicePill(
                        label: time,
                        selected: time == selectedTime,
                        onTap: () => setState(() => _time = time),
                      );
                    },
                  ),
                ),
              ],
              _label('Filial'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: _FieldButton(
                  icon: AppIconKind.store,
                  text: branch?.label ?? 'Filialni tanlang',
                  muted: branch == null,
                  onTap: () => showBranchPicker(context, ref),
                ),
              ),
              _label('Ustidagi yozuv'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: TextField(
                  controller: _inscription,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Masalan: Tug‘ilgan kuning bilan, Mubina!',
                    counterText: '',
                  ),
                ),
              ),
              _label('Istaklaringiz'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: TextField(
                  controller: _wishes,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 600,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Ta’mi, rangi, bezagi, qavati...',
                    counterText: '',
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                child: NoticeBox(
                  icon: AppIconKind.clock,
                  text: [
                    settings.customCakeNote,
                    if (selectedTime != null)
                      'Eng yaqin vaqt: ${formatDayLong(selectedDate)}, $selectedTime',
                  ].join('\n'),
                ),
              ),
            ],
          ),
        ),
        BottomActionPanel(
          child: Row(
            children: [
              if (branch != null && branch.phone.isNotEmpty) ...[
                CircleIconButton(
                  icon: AppIconKind.phone,
                  label: 'Qo‘ng‘iroq qilish: ${formatPhone(branch.phone)}',
                  size: 50,
                  onTap: () => _call(branch.phone),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: FilledButton.icon(
                  onPressed: _write,
                  icon: const AppIcon(
                    AppIconKind.send,
                    size: 19,
                    color: AppColors.gold,
                  ),
                  label: const Text('Telegramda yozish'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 9),
    child: SectionTitle(text),
  );

  Widget _cakeProductRail(List<Product> products) => SizedBox(
    height: 252,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      itemCount: products.length,
      separatorBuilder: (_, _) => const SizedBox(width: 10),
      itemBuilder: (context, index) {
        final product = products[index];
        final selected = product.id == _selectedProductId;
        return Semantics(
          key: ValueKey('cake-product-${product.id}'),
          button: true,
          selected: selected,
          child: GestureDetector(
            onTap: () => setState(
              () => _selectedProductId = selected ? null : product.id,
            ),
            child: Container(
              width: _tileWidth,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected ? AppColors.burgundy : AppColors.line,
                  width: selected ? 2.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: double.infinity,
                      height: 138,
                      child: AppImage(product.imageKey),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: selected ? AppColors.burgundy : AppColors.ink,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(formatMoney(product.price), style: AppTypography.price),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _FieldButton extends StatelessWidget {
  const _FieldButton({
    required this.icon,
    required this.text,
    required this.muted,
    required this.onTap,
  });

  final AppIconKind icon;
  final String text;
  final bool muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.card,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: AppColors.line, width: 1.2),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
        child: Row(
          children: [
            AppIcon(icon, size: 19, color: AppColors.burgundy),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: AppTypography.body.copyWith(
                  color: muted ? AppColors.muted : AppColors.ink,
                  fontWeight: muted ? FontWeight.w400 : FontWeight.w700,
                ),
              ),
            ),
            const AppIcon(
              AppIconKind.chevronRight,
              size: 17,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
    ),
  );
}
