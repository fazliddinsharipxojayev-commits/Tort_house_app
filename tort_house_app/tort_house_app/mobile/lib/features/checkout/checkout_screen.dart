import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/motion.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/links.dart';
import '../../core/utils/money.dart';
import '../../core/utils/order_text.dart';
import '../../core/utils/phone.dart';
import '../../data/models/bakery_models.dart';
import '../../data/repositories/repository.dart';
import '../../state/app_providers.dart';
import '../../widgets/app_icons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/bottom_sheet_host.dart';
import '../../widgets/calendar_sheet.dart';
import '../../widgets/common.dart';
import '../../widgets/map_view.dart';
import '../../widgets/zone_picker.dart';
import 'order_time.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  final _comment = TextEditingController();

  final _whereKey = GlobalKey();
  final _whoKey = GlobalKey();
  final _whenKey = GlobalKey();

  DateTime? _day;
  String? _time;
  OrderFailure? _failure;
  var _showErrors = false;
  var _sending = false;

  /// Takror yuborishda bir xil kalit ishlatiladi, buyurtma ikki marta tushmaydi.
  String? _token;
  String? _signature;

  @override
  void initState() {
    super.initState();
    final customer = ref.read(customerProvider);
    _name = TextEditingController(text: customer?.name);
    _phone = TextEditingController(text: phoneFieldText(customer?.phone));
  }

  @override
  void dispose() {
    for (final controller in [_name, _phone, _comment]) {
      controller.dispose();
    }
    super.dispose();
  }

  _Checkout _read(WidgetRef ref) {
    final cart = ref.watch(cartSummaryProvider);
    final branch = ref.watch(branchProvider);
    final method = ref.watch(orderMethodProvider);
    final address = ref.watch(deliveryAddressProvider);
    final settings = ref.watch(settingsProvider);
    final code = ref.watch(promoCodeProvider);
    final promo = code == null
        ? null
        : ref
              .watch(promosProvider)
              .where((item) => item.code?.toUpperCase() == code.toUpperCase())
              .where((item) => item.discountPercent > 0)
              .firstOrNull;
    final now = tashkentNow();
    final days = branch == null
        ? const <DateTime>[]
        : OrderTime.days(branch, now);
    final day = days.contains(_day) ? _day : days.firstOrNull;
    final slots = branch == null || day == null
        ? const <String>[]
        : OrderTime.slots(branch, day, now);
    return _Checkout(
      cart: cart,
      branch: branch,
      method: method,
      address: address,
      settings: settings,
      now: now,
      days: days,
      day: day,
      slots: slots,
      time: slots.contains(_time) ? _time : null,
      promo: promo,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = _read(ref);
    if (state.cart.isEmpty && !_sending) {
      return Column(
        children: [
          PageHeader(title: 'Rasmiylashtirish', onBack: () => goBack(context)),
          EmptyState(
            title: 'Savat bo‘sh',
            message: 'Buyurtma berish uchun mahsulot tanlang',
            actionLabel: 'Menyuga o‘tish',
            onAction: () => context.go('/menu'),
          ),
        ],
      );
    }

    return Column(
      children: [
        PageHeader(title: 'Rasmiylashtirish', onBack: () => goBack(context)),
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _MethodSwitch(
                  method: state.method,
                  onChanged: (method) {
                    ref.read(orderMethodProvider.notifier).setMethod(method);
                    final payment = ref.read(paymentMethodProvider);
                    if (method == OrderMethod.delivery) {
                      ref.read(paymentMethodProvider.notifier).set('Karta');
                    } else if (!const {'Naqd', 'Karta'}.contains(payment)) {
                      ref.read(paymentMethodProvider.notifier).set('Naqd');
                    }
                    setState(() => _failure = null);
                  },
                ),
                const SizedBox(height: 14),
                KeyedSubtree(key: _whereKey, child: _where(state)),
                const SizedBox(height: 14),
                KeyedSubtree(key: _whoKey, child: _who()),
                const SizedBox(height: 14),
                KeyedSubtree(key: _whenKey, child: _when(state)),
                const SizedBox(height: 14),
                _payment(state.method),
                const SizedBox(height: 14),
                _extras(state),
                const SizedBox(height: 14),
                _Summary(state: state),
              ],
            ),
          ),
        ),
        BottomActionPanel(child: _bottom(state)),
      ],
    );
  }

  Widget _bottom(_Checkout state) {
    final failure = _failure;
    final closed = !state.settings.ordersEnabled;
    final viaTelegram = closed || (failure != null && !failure.catalogChanged);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (closed || failure != null) ...[
          NoticeBox(
            color: AppColors.danger,
            background: AppColors.dangerBg,
            text: closed
                ? const OrderFailure('ORDERS_DISABLED').message
                : failure!.message,
          ),
          const SizedBox(height: 10),
        ],
        if (viaTelegram) ...[
          OutlinedButton.icon(
            onPressed: _sending ? null : () => _sendToTelegram(state),
            icon: const AppIcon(
              AppIconKind.send,
              size: 18,
              color: AppColors.burgundy,
            ),
            label: const Text('Telegram orqali yuborish'),
          ),
          if (!closed) const SizedBox(height: 8),
        ],
        if (!closed)
          FilledButton(
            onPressed: _sending ? null : () => _submit(state),
            child: _sending
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.6,
                      color: AppColors.burgundy,
                    ),
                  )
                : Text('Buyurtma berish · ${formatMoney(state.total)}'),
          ),
      ],
    );
  }

  // ------------------------------------------------------------- bo‘limlar

  Widget _where(_Checkout state) {
    final branch = state.branch;
    final delivery = state.method == OrderMethod.delivery;
    final address = state.address;
    return SurfaceBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            delivery ? 'Yetkazib berish manzili' : 'Qaysi filialdan olasiz',
            trailing: delivery && address != null
                ? _TextAction(
                    label: 'O‘zgartirish',
                    onTap: () => context.push('/address'),
                  )
                : null,
          ),
          const SizedBox(height: 10),
          if (delivery && address != null) ...[
            Semantics(
              button: true,
              label: 'Kartani ochish',
              child: GestureDetector(
                onTap: () => context.push('/address'),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: MiniMap(
                    latitude: address.latitude,
                    longitude: address.longitude,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(address.label, style: AppTypography.bodyStrong),
            if (address.note.isNotEmpty)
              Text(address.note, style: AppTypography.caption),
          ] else if (delivery)
            OutlinedButton.icon(
              onPressed: () => context.push('/address'),
              icon: const AppIcon(
                AppIconKind.pin,
                size: 19,
                color: AppColors.burgundy,
              ),
              label: const Text('Kartadan tanlash'),
            ),
          if (delivery && address != null && state.needsZone) ...[
            const SizedBox(height: 10),
            ZoneRow(zone: state.zone, onTap: () => _pickZone(state)),
          ],
          if (delivery) const SizedBox(height: 12),
          _BranchRow(branch: branch, delivery: delivery),
          if (_showErrors || state.tooFar || state.deliveryOff)
            if (state.whereProblem case final problem?)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: NoticeBox(
                  color: AppColors.danger,
                  background: AppColors.dangerBg,
                  text: problem,
                ),
              ),
        ],
      ),
    );
  }

  Future<void> _pickZone(_Checkout state) async {
    final zone = await showLocationPicker(
      context,
      state.deliveryZones,
      selectedId: state.zone?.id,
    );
    if (!mounted || zone == null) return;
    ref
        .read(addressesProvider.notifier)
        .select(state.address!.withZone(zone.id));
    setState(() => _failure = null);
  }

  Widget _who() => SurfaceBox(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Qabul qiluvchi'),
        const SizedBox(height: 10),
        CustomerFields(
          name: _name,
          phone: _phone,
          showErrors: _showErrors,
          onChanged: () => setState(() {}),
        ),
      ],
    ),
  );

  Widget _when(_Checkout state) {
    if (state.branch == null) {
      return const SurfaceBox(
        child: SectionTitle('Qachonga: avval filialni tanlang'),
      );
    }
    final day = state.day;
    final quickDays = state.days.take(6).toList();
    final custom = day != null && !quickDays.contains(day);
    return SurfaceBox(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [const SectionTitle('Qachonga kerak')],
            ),
          ),
          const SizedBox(height: 10),
          _PillRow(
            children: [
              for (final item in quickDays)
                ChoicePill(
                  label: dayLabel(item, state.now),
                  selected: item == day,
                  onTap: () => setState(() => _day = item),
                ),
              ChoicePill(
                label: custom ? dayLabel(day, state.now) : 'Boshqa kun',
                selected: custom,
                onTap: () => _pickDay(state),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _PillRow(
            children: [
              for (final (index, slot) in state.slots.indexed)
                ChoicePill(
                  key: ValueKey('checkout-time-$slot'),
                  label:
                      index == 0 &&
                          state.method == OrderMethod.pickup &&
                          day != null &&
                          dateOnly(day) == dateOnly(state.now)
                      ? 'Ikki soat ichida · $slot'
                      : slot,
                  selected: slot == state.time,
                  onTap: () => setState(() => _time = slot),
                ),
            ],
          ),
          if (_showErrors && state.timeMissing)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Text(
                'Soatni tanlang',
                style: AppTypography.caption.copyWith(color: AppColors.danger),
              ),
            ),
        ],
      ),
    );
  }

  Widget _payment(OrderMethod method) {
    final selected = ref.watch(paymentMethodProvider);
    final delivery = method == OrderMethod.delivery;
    final payments = delivery ? const ['Karta'] : const ['Naqd', 'Karta'];
    final selectedPayment = delivery
        ? 'Karta'
        : payments.contains(selected)
        ? selected
        : 'Naqd';
    return SurfaceBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('To‘lov usuli'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final payment in payments)
                ChoicePill(
                  label: payment,
                  selected: payment == selectedPayment,
                  onTap: () =>
                      ref.read(paymentMethodProvider.notifier).set(payment),
                ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Hozir pul yechilmaydi. To‘lov buyurtmani olganda, tanlagan usulingizda qilinadi.',
            style: AppTypography.caption,
          ),
        ],
      ),
    );
  }

  Widget _extras(_Checkout state) => SurfaceBox(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Izoh'),
        const SizedBox(height: 10),
        TextField(
          controller: _comment,
          minLines: 1,
          maxLines: 4,
          maxLength: 400,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Izoh: tortdagi yozuv, sham va boshqalar (ixtiyoriy)',
            counterText: '',
          ),
        ),
      ],
    ),
  );

  // --------------------------------------------------------------- amallar

  Future<void> _pickDay(_Checkout state) async {
    final picked = await showCalendarSheet(
      context,
      title: 'Qaysi kunga kerak?',
      first: state.days.first,
      last: state.days.last,
      selected: state.day,
    );
    if (picked != null && mounted) setState(() => _day = picked);
  }

  /// Hamma maydon to‘g‘ri bo‘lsa, buyurtmani qaytaradi. Aks holda birinchi
  /// xatoga suriladi.
  OrderDraft? _draft(_Checkout state) {
    final name = _name.text.trim();
    final phone = normalizePhone(_phone.text);
    final problem = state.whereProblem != null
        ? _whereKey
        : name.length < 2 || phone == null
        ? _whoKey
        : state.timeMissing
        ? _whenKey
        : null;
    if (problem != null) {
      setState(() => _showErrors = true);
      final target = problem.currentContext;
      if (target != null) {
        unawaited(
          Scrollable.ensureVisible(
            target,
            duration: Motion.chipScrollDuration,
            curve: Motion.easeOut,
          ),
        );
      }
      unawaited(HapticFeedback.mediumImpact());
      return null;
    }

    final delivery = state.method == OrderMethod.delivery;
    return OrderDraft(
      token: _token ?? newToken(),
      method: state.method,
      branch: state.branch!,
      customer: Customer(name: name, phone: phone!),
      payment: state.method == OrderMethod.delivery
          ? 'Karta'
          : const {'Naqd', 'Karta'}.contains(ref.read(paymentMethodProvider))
          ? ref.read(paymentMethodProvider)
          : 'Naqd',
      lines: [
        for (final line in state.cart.orderable)
          OrderLine(
            productId: line.product.id,
            quantity: line.quantity,
            name: line.product.name,
            price: line.product.price,
          ),
      ],
      itemsTotal: state.cart.itemsTotal,
      deliveryFee: state.fee,
      discount: state.discount,
      wantedDate: isoDate(state.day!),
      wantedTime: state.time,
      address: delivery ? state.address : null,
      zone: delivery ? state.zone : null,
      comment: _comment.text.trim(),
      promoCode: state.promo?.code,
    );
  }

  Future<void> _submit(_Checkout state) async {
    if (_sending) return;
    var draft = _draft(state);
    if (draft == null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _failure = null;
    });

    final orders = ref.read(ordersProvider.notifier);
    try {
      final signature = '${draft.toPayload()..remove('token')}';
      if (_token != null && _signature != signature) {
        // Oldingi urinish javobsiz qolgan va mijoz nimanidir o‘zgartirgan:
        // avval eskisi bazaga tushganmi, tekshiramiz.
        final earlier = await orders.recover(_token!);
        if (!mounted) return;
        if (earlier != null) {
          AppToast.show(context, 'Buyurtmangiz avval yuborilgan ekan');
          _finish(draft, earlier);
          return;
        }
        _token = null;
        draft = _draft(state)!;
      }
      _token = draft.token;
      _signature = signature;
      final order = await orders.submit(draft);
      if (mounted) _finish(draft, order);
    } on OrderFailure catch (failure) {
      if (!mounted) return;
      if (failure.code != OrderFailure.offline.code) _token = null;
      if (failure.catalogChanged) {
        unawaited(ref.read(catalogProvider.notifier).refresh());
      }
      setState(() {
        _sending = false;
        _failure = failure;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _failure = const OrderFailure('UNKNOWN');
      });
    }
  }

  void _finish(OrderDraft draft, BakeryOrder order) {
    ref.read(customerProvider.notifier).save(draft.customer);
    ref.read(cartProvider.notifier).clear();
    ref.read(promoCodeProvider.notifier).set(null);
    unawaited(HapticFeedback.mediumImpact());
    context.go('/orders/${order.token}?new=1');
  }

  Future<void> _sendToTelegram(_Checkout state) async {
    final draft = _draft(state);
    if (draft == null) return;
    final message = orderMessage(draft);
    final username = state.settings.telegram;
    if (await Links.telegram(username, text: message)) return;
    await Links.copy(message);
    if (mounted) {
      AppToast.show(
        context,
        'Telegram ochilmadi, xabar nusxalandi: @$username',
      );
    }
  }
}

/// Bir kadrdagi hisob-kitob: ekran va yuborish bir xil qiymatni ishlatadi.
class _Checkout {
  const _Checkout({
    required this.cart,
    required this.branch,
    required this.method,
    required this.address,
    required this.settings,
    required this.now,
    required this.days,
    required this.day,
    required this.slots,
    required this.time,
    required this.promo,
  });

  final CartSummary cart;
  final Branch? branch;
  final OrderMethod method;
  final DeliveryAddress? address;
  final ShopSettings settings;
  final DateTime now;
  final List<DateTime> days;
  final DateTime? day;
  final List<String> slots;

  final String? time;
  final Promo? promo;

  bool get _delivery => method == OrderMethod.delivery;

  List<DeliveryZone> get deliveryZones => settings.deliveryLocations.isNotEmpty
      ? settings.deliveryLocations
      : branch?.deliveryZones ?? const [];

  /// Bu filialda yetkazish narxi joyiga qarab har xil.
  bool get needsZone => _delivery && deliveryZones.isNotEmpty;

  DeliveryZone? get zone => needsZone
      ? deliveryZones.where((item) => item.id == address?.zoneId).firstOrNull
      : null;

  bool get feeUnknown => needsZone && zone == null;

  int get fee =>
      !_delivery || feeUnknown ? 0 : zone?.fee ?? settings.deliveryFee;
  int get discount => cart.itemsTotal * (promo?.discountPercent ?? 0) ~/ 100;
  int get total => cart.itemsTotal - discount + fee;

  bool get timeMissing => time == null;

  bool get deliveryOff =>
      _delivery && branch != null && !branch!.deliveryEnabled;

  double? get distance => !_delivery || address == null
      ? null
      : branch?.distanceTo(address!.latitude, address!.longitude);

  bool get tooFar {
    final km = distance;
    return !needsZone &&
        settings.deliveryRadiusKm > 0 &&
        km != null &&
        km > settings.deliveryRadiusKm;
  }

  String? get whereProblem {
    if (branch == null) return 'Filialni tanlang.';
    if (deliveryOff) return const OrderFailure('DELIVERY_DISABLED').message;
    if (_delivery && address == null) {
      return const OrderFailure('BAD_LOCATION').message;
    }
    if (tooFar) return const OrderFailure('TOO_FAR').message;
    if (feeUnknown) return const OrderFailure('BAD_ZONE').message;
    return null;
  }
}

class _MethodSwitch extends StatelessWidget {
  const _MethodSwitch({required this.method, required this.onChanged});

  final OrderMethod method;
  final ValueChanged<OrderMethod> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.sand,
      borderRadius: BorderRadius.circular(16),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        height: 46,
        child: Stack(
          children: [
            AnimatedPositioned(
              key: const ValueKey('checkout-method-indicator'),
              duration: Motion.chipIndicatorDuration,
              curve: Motion.slide,
              left: method == OrderMethod.delivery
                  ? 0
                  : constraints.maxWidth / 2,
              top: 0,
              bottom: 0,
              width: constraints.maxWidth / 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.burgundy,
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
            Row(
              children: [
                for (final item in OrderMethod.values)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: item == method,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(item),
                        child: SizedBox(
                          height: 46,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AppIcon(
                                item == OrderMethod.delivery
                                    ? AppIconKind.truck
                                    : AppIconKind.store,
                                size: 19,
                                color: item == method
                                    ? AppColors.gold
                                    : AppColors.burgundy,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: AnimatedDefaultTextStyle(
                                  duration: Motion.chipSelectionDuration,
                                  curve: Motion.ease,
                                  style: AppTypography.bodyStrong.copyWith(
                                    fontSize: 14,
                                    color: item == method
                                        ? AppColors.card
                                        : AppColors.burgundy,
                                  ),
                                  child: Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _BranchRow extends ConsumerWidget {
  const _BranchRow({required this.branch, required this.delivery});

  final Branch? branch;
  final bool delivery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = branch;
    return Row(
      children: [
        const AppIcon(AppIconKind.store, size: 20, color: AppColors.burgundy),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item == null
                    ? 'Filial tanlanmagan'
                    : delivery
                    ? '${item.label}idan yetkaziladi'
                    : item.label,
                style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
              ),
              if (item != null && !delivery)
                Text(
                  [
                    if (item.address.isNotEmpty) item.address,
                    item.hours,
                  ].join(', '),
                  style: AppTypography.caption,
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _TextAction(
          label: item == null ? 'Tanlash' : 'Almashtirish',
          onTap: () => showBranchPicker(context, ref),
        ),
      ],
    );
  }
}

class _TextAction extends StatelessWidget {
  const _TextAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            color: AppColors.burgundy,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ),
  );
}

class _PillRow extends StatelessWidget {
  const _PillRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          child,
        ],
      ],
    ),
  );
}

class _Summary extends StatelessWidget {
  const _Summary({required this.state});

  final _Checkout state;

  @override
  Widget build(BuildContext context) => SurfaceBox(
    color: AppColors.selectedOpt,
    child: Column(
      children: [
        for (final line in state.cart.orderable)
          SummaryRow(
            label: line.quantity == 1
                ? line.product.name
                : '${line.product.name}, ${line.quantity} ta',
            value: formatMoney(line.total),
          ),
        if (state.discount > 0)
          SummaryRow(
            label: 'Chegirma ${state.promo!.discountPercent}%',
            value: formatMoney(-state.discount),
          ),
        if (state.method == OrderMethod.delivery)
          SummaryRow(
            label: 'Yetkazib berish',
            value: state.feeUnknown
                ? 'joyga qarab'
                : state.fee > 0
                ? formatMoney(state.fee)
                : 'Bepul',
          ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Divider(height: 1, color: AppColors.line),
        ),
        SummaryRow(
          label: 'Jami',
          value: formatMoney(state.total),
          strong: true,
        ),
      ],
    ),
  );
}

class SummaryRow extends StatelessWidget {
  const SummaryRow({
    required this.label,
    required this.value,
    super.key,
    this.strong = false,
  });

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: strong ? AppTypography.bodyStrong : AppTypography.body,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: strong
              ? AppTypography.price.copyWith(fontSize: 17)
              : AppTypography.body.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}
