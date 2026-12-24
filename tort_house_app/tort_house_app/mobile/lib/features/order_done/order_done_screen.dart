import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/motion.dart';
import '../../core/theme/typography.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/links.dart';
import '../../core/utils/money.dart';
import '../../core/utils/phone.dart';
import '../../data/models/bakery_models.dart';
import '../../data/repositories/repository.dart';
import '../../state/app_providers.dart';
import '../../widgets/app_icons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/bottom_sheet_host.dart';
import '../../widgets/celebration.dart';
import '../../widgets/common.dart';
import '../../widgets/effects.dart';
import '../../widgets/map_view.dart';
import '../checkout/checkout_screen.dart' show SummaryRow;

/// Buyurtma holati: bosqichlar admin paneldan keladi, taxminiy emas.
class OrderScreen extends ConsumerStatefulWidget {
  const OrderScreen({required this.token, super.key, this.justPlaced = false});

  final String token;
  final bool justPlaced;

  @override
  ConsumerState<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends ConsumerState<OrderScreen> {
  static const _pollEvery = Duration(seconds: 20);

  Timer? _timer;
  var _offline = false;
  var _cancelling = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_pollEvery, (_) => _refresh());
    if (!widget.justPlaced) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final updated = await ref.read(ordersProvider.notifier).refresh();
    if (mounted && _offline == updated) setState(() => _offline = !updated);
  }

  Future<void> _cancel(BakeryOrder order) async {
    final confirmed = await showConfirmSheet(
      context,
      title: 'Buyurtmani bekor qilasizmi?',
      description: '${order.number} raqamli buyurtma bekor qilinadi',
      confirmLabel: 'Bekor qilish',
      cancelLabel: 'Yo‘q, qolsin',
    );
    if (!confirmed || !mounted) return;
    setState(() => _cancelling = true);
    try {
      await ref.read(ordersProvider.notifier).cancel(order.token);
      if (mounted) AppToast.show(context, 'Buyurtma bekor qilindi');
    } on OrderFailure catch (failure) {
      if (mounted) AppToast.show(context, failure.message);
      await _refresh();
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  void _repeat(BakeryOrder order) {
    final products = ref.read(allProductsProvider);
    final branchId = ref.read(branchProvider)?.id;
    final cart = ref.read(cartProvider.notifier);
    var added = 0;
    for (final line in order.lines) {
      if (products[line.productId]?.availableIn(branchId) ?? false) {
        cart.add(line.productId, line.quantity);
        added++;
      }
    }
    if (added == 0) {
      AppToast.show(context, 'Bu mahsulotlar tanlangan filialda hozir yo‘q');
      return;
    }
    if (added < order.lines.length) {
      AppToast.show(context, 'Ba’zi mahsulotlar hozir yo‘q, qolgani savatda');
    }
    context.push('/cart');
  }

  @override
  Widget build(BuildContext context) {
    final order = ref
        .watch(ordersProvider)
        .where((item) => item.token == widget.token)
        .firstOrNull;
    if (order == null) {
      return Column(
        children: [
          PageHeader(title: 'Buyurtma', onBack: () => goBack(context)),
          EmptyState(
            title: 'Buyurtma topilmadi',
            message: 'U boshqa telefondan berilgan bo‘lishi mumkin',
            actionLabel: 'Bosh sahifa',
            onAction: () => context.go('/'),
          ),
        ],
      );
    }

    final branch = ref
        .watch(branchesProvider)
        .where((item) => item.id == order.branchId)
        .firstOrNull;

    return Column(
      children: [
        PageHeader(title: order.number, onBack: () => goBack(context)),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.burgundy,
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
              children: [
                if (widget.justPlaced && order.status == OrderStatus.created)
                  _Thanks(order: order),
                if (_offline) ...[
                  const NoticeBox(
                    text: 'Internet yo‘q. Oxirgi ma’lum holat ko‘rsatilyapti.',
                  ),
                  const SizedBox(height: 12),
                ],
                _Steps(order: order),
                const SizedBox(height: 14),
                _Place(order: order, branch: branch),
                const SizedBox(height: 14),
                _Items(order: order),
                const SizedBox(height: 18),
                if (branch != null && branch.phone.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () async {
                      if (!await Links.call(branch.phone) && context.mounted) {
                        AppToast.show(context, formatPhone(branch.phone));
                      }
                    },
                    icon: const AppIcon(
                      AppIconKind.phone,
                      size: 18,
                      color: AppColors.burgundy,
                    ),
                    label: const Text('Filialga qo‘ng‘iroq qilish'),
                  ),
                if (order.status.isFinal) ...[
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: () => _repeat(order),
                    child: const Text('Qayta buyurtma berish'),
                  ),
                ],
                if (order.status == OrderStatus.created) ...[
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: _cancelling ? null : () => _cancel(order),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        _cancelling
                            ? 'Bekor qilinmoqda...'
                            : 'Buyurtmani bekor qilish',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Thanks extends StatelessWidget {
  const _Thanks({required this.order});

  final BakeryOrder order;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: AppColors.burgundy,
      borderRadius: BorderRadius.circular(22),
      image: const DecorationImage(
        image: AssetImage('assets/images/promo_pattern.jpg'),
        fit: BoxFit.cover,
        alignment: Alignment.centerLeft,
      ),
    ),
    child: Celebration(
      child: Column(
        children: [
          Text(
            'Buyurtma yuborildi!',
            textAlign: TextAlign.center,
            style: AppTypography.productTitle.copyWith(
              color: AppColors.card,
              fontSize: 25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Filial qabul qilib, telefoningizga qo‘ng‘iroq qiladi. '
            'Holatini shu yerda kuzatib turasiz.',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: AppColors.sand),
          ),
        ],
      ),
    ),
  );
}

class _Steps extends StatelessWidget {
  const _Steps({required this.order});

  final BakeryOrder order;

  @override
  Widget build(BuildContext context) {
    if (order.status == OrderStatus.cancelled) {
      return const NoticeBox(
        icon: AppIconKind.close,
        color: AppColors.danger,
        background: AppColors.dangerBg,
        text: 'Buyurtma bekor qilindi',
      );
    }
    final steps = OrderStatus.steps(order.method);
    final current = steps.indexOf(order.status);
    return SurfaceBox(
      child: Column(
        children: [
          for (final (index, step) in steps.indexed)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    _StepDot(
                      reached: index <= current,
                      current: index == current && !order.status.isFinal,
                    ),
                    if (index < steps.length - 1)
                      AnimatedContainer(
                        duration: Motion.gridSwapDuration,
                        width: 2,
                        height: 18,
                        color: index < current
                            ? AppColors.burgundy
                            : AppColors.sand,
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      step.label,
                      style: AppTypography.body.copyWith(
                        color: index == current
                            ? AppColors.burgundy
                            : index < current
                            ? AppColors.ink
                            : AppColors.muted,
                        fontWeight: index == current
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Bosqich belgisi. Hozirgisi atrofida halqa tarqaladi: buyurtma jarayonda.
class _StepDot extends StatefulWidget {
  const _StepDot({required this.reached, required this.current});

  final bool reached;
  final bool current;

  @override
  State<_StepDot> createState() => _StepDotState();
}

class _StepDotState extends State<_StepDot>
    with SingleTickerProviderStateMixin {
  static const _size = 26.0;

  late final _pulse = AnimationController(
    vsync: this,
    duration: Motion.pulseDuration,
  );
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _play();
  }

  @override
  void didUpdateWidget(covariant _StepDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.current != widget.current) _play();
  }

  void _play() {
    if (widget.current && !reduceMotion(context)) {
      _pulse.repeat(count: 8);
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _pulse,
    builder: (_, child) => DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          if (_pulse.isAnimating)
            BoxShadow(
              color: AppColors.burgundy.withValues(
                alpha: 0.26 * (1 - _pulse.value),
              ),
              spreadRadius: 9 * Curves.easeOut.transform(_pulse.value),
            ),
        ],
      ),
      child: child,
    ),
    child: AnimatedContainer(
      duration: Motion.gridSwapDuration,
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        color: widget.reached ? AppColors.burgundy : AppColors.sand,
        shape: BoxShape.circle,
      ),
      child: AnimatedScale(
        scale: widget.reached ? 1 : 0,
        duration: Motion.popDuration,
        curve: Curves.easeOutBack,
        child: const Center(
          child: AppIcon(
            AppIconKind.check,
            size: 14,
            strokeWidth: 3,
            color: AppColors.card,
          ),
        ),
      ),
    ),
  );
}

class _Place extends StatelessWidget {
  const _Place({required this.order, required this.branch});

  final BakeryOrder order;
  final Branch? branch;

  @override
  Widget build(BuildContext context) {
    final delivery = order.method == OrderMethod.delivery;
    final date = order.wantedDate;
    final time = order.wantedTime;
    return SurfaceBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (delivery &&
              order.latitude != null &&
              order.longitude != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: MiniMap(
                latitude: order.latitude!,
                longitude: order.longitude!,
                height: 110,
              ),
            ),
            const SizedBox(height: 12),
          ],
          _Line(
            icon: delivery ? AppIconKind.pin : AppIconKind.store,
            title: delivery
                ? [
                    if (order.deliveryZone.isNotEmpty) order.deliveryZone,
                    order.address ?? 'Kartada belgilangan joy',
                  ].join(', ')
                : branch?.label ?? 'Filial',
            subtitle: delivery
                ? branch == null
                      ? 'Yetkazib berish'
                      : '${branch!.label}idan yetkaziladi'
                : 'Olib ketish${branch == null || branch!.address.isEmpty ? '' : ': ${branch!.address}'}',
          ),
          if (!delivery && branch != null) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () async {
                  if (!await Links.branch(branch!) && context.mounted) {
                    AppToast.show(context, 'Xaritani ochib bo‘lmadi');
                  }
                },
                icon: const AppIcon(
                  AppIconKind.pin,
                  size: 18,
                  color: AppColors.burgundy,
                ),
                label: const Text('Yo‘lni ko‘rsatish'),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _Line(
            icon: AppIconKind.clock,
            title: time != null && date != null
                ? '${formatDayLong(date)}, soat $time'
                : 'Imkon qadar tez',
            subtitle: 'Buyurtma berilgan: ${formatMoment(order.createdAt)}',
          ),
          if (order.comment.isNotEmpty) ...[
            const SizedBox(height: 12),
            _Line(
              icon: AppIconKind.note,
              title: order.comment,
              subtitle: 'Izoh',
            ),
          ],
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final AppIconKind icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppIcon(icon, size: 20, color: AppColors.burgundy),
      const SizedBox(width: 11),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(subtitle, style: AppTypography.caption),
          ],
        ),
      ),
    ],
  );
}

class _Items extends StatelessWidget {
  const _Items({required this.order});

  final BakeryOrder order;

  @override
  Widget build(BuildContext context) => SurfaceBox(
    color: AppColors.selectedOpt,
    child: Column(
      children: [
        for (final line in order.lines)
          SummaryRow(
            label: line.quantity == 1
                ? line.name
                : '${line.name}, ${line.quantity} ta',
            value: formatMoney(line.total),
          ),
        if (order.discount > 0)
          SummaryRow(
            label: order.promoCode == null
                ? 'Chegirma'
                : 'Chegirma ${order.promoCode}',
            value: formatMoney(-order.discount),
          ),
        if (order.method == OrderMethod.delivery)
          SummaryRow(
            label: 'Yetkazib berish',
            value: order.deliveryFee > 0
                ? formatMoney(order.deliveryFee)
                : 'Bepul',
          ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Divider(height: 1, color: AppColors.line),
        ),
        SummaryRow(
          label: 'Jami, ${order.payment}',
          value: formatMoney(order.total),
          strong: true,
        ),
      ],
    ),
  );
}
