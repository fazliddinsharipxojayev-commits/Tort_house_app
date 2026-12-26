import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/motion.dart';
import '../../core/theme/typography.dart';
import '../../data/location_service.dart';
import '../../data/models/bakery_models.dart';
import '../../state/app_providers.dart';
import '../../widgets/app_icons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/bottom_sheet_host.dart';
import '../../widgets/common.dart';
import '../../widgets/map_view.dart';
import '../../widgets/zone_picker.dart';

/// Manzilni kartadan tanlash: nishon o‘rtada turadi, mijoz kartani suradi
/// yoki «Mening joyim»ni bosadi. Ko‘cha nomini yozish shart emas.
class AddressScreen extends ConsumerStatefulWidget {
  const AddressScreen({super.key, this.addNew = false});

  /// `true` bo‘lsa, saqlangan manzil emas, yangi joydan boshlanadi.
  final bool addNew;

  @override
  ConsumerState<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends ConsumerState<AddressScreen> {
  static const _fallbackLabel = 'Kartada belgilangan joy';

  final _map = MapController();
  final _note = TextEditingController();
  final _retryTiles = StreamController<void>.broadcast();

  late LatLng _center;
  late double _zoom;
  LatLng? _me;
  String? _label;
  String? _zoneId;
  LocationProblem? _problem;
  Timer? _settle;
  var _request = 0;
  var _picked = false;
  var _moving = false;
  var _locating = false;
  var _describing = false;
  var _tilesFailed = false;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    final saved = widget.addNew ? null : ref.read(deliveryAddressProvider);
    if (saved != null) {
      _center = LatLng(saved.latitude, saved.longitude);
      _zoom = 17;
      _label = saved.label;
      _note.text = saved.note;
      _zoneId = saved.zoneId;
      _picked = true;
      return;
    }
    final branches = ref.read(branchesProvider);
    final branch =
        ref.read(branchProvider) ??
        branches.where((item) => item.hasLocation).firstOrNull;
    _center = branch != null && branch.hasLocation
        ? LatLng(branch.latitude!, branch.longitude!)
        : const LatLng(41.0727779, 71.8115019);
    _zoom = 15;
    WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
  }

  @override
  void dispose() {
    _settle?.cancel();
    _note.dispose();
    unawaited(_retryTiles.close());
    _map.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    if (_locating || !mounted) return;
    setState(() {
      _locating = true;
      _problem = null;
    });
    final result = await ref.read(locationServiceProvider).current();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _problem = result.problem;
    });
    if (result.latitude == null) return;
    final point = LatLng(result.latitude!, result.longitude!);
    setState(() => _me = point);
    _goTo(point);
  }

  void _goTo(LatLng point, {double zoom = 17, bool picked = true}) {
    _map.move(point, zoom);
    _settle?.cancel();
    setState(() {
      _center = point;
      _moving = false;
      _picked = _picked || picked;
    });
    if (picked) unawaited(_describe());
  }

  void _onMoved(MapCamera camera, bool byHand) {
    if (!byHand) return;
    _center = camera.center;
    if (!_moving || !_picked) {
      setState(() {
        _moving = true;
        _picked = true;
        _problem = null;
      });
    }
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => _moving = false);
      unawaited(_describe());
    });
  }

  Future<void> _describe() async {
    final request = ++_request;
    final point = _center;
    setState(() => _describing = true);
    final label = await ref
        .read(locationServiceProvider)
        .describe(point.latitude, point.longitude);
    if (!mounted || request != _request) return;
    setState(() {
      _describing = false;
      _label = label ?? _fallbackLabel;
    });
  }

  Future<void> _confirm() async {
    if (_saving) return;
    _saving = true;
    unawaited(HapticFeedback.selectionClick());
    // Filial hali tanlanmagan bo‘lsa, yetkazish narxi ham ma’lum emas.
    if (ref.read(branchProvider) == null) {
      await showBranchPicker(context, ref);
      if (!mounted) return;
    }
    final branch = ref.read(branchProvider);
    final zones = _deliveryZones(branch);
    if (zones.isNotEmpty &&
        zones.where((zone) => zone.id == _zoneId).firstOrNull == null) {
      await _pickZone(zones);
      if (!mounted) return;
      if (zones.where((zone) => zone.id == _zoneId).firstOrNull == null) {
        _saving = false;
        return;
      }
    }
    ref
        .read(addressesProvider.notifier)
        .select(
          DeliveryAddress(
            latitude: _center.latitude,
            longitude: _center.longitude,
            label: _label ?? _fallbackLabel,
            note: _note.text.trim(),
            zoneId: _zoneId,
          ),
        );
    ref.read(orderMethodProvider.notifier).setMethod(OrderMethod.delivery);
    AppToast.show(context, 'Manzil saqlandi');
    _saving = false;
    goBack(context);
  }

  List<DeliveryZone> _deliveryZones(Branch? branch) {
    final shared = ref.read(settingsProvider).deliveryLocations;
    return shared.isNotEmpty ? shared : branch?.deliveryZones ?? const [];
  }

  Future<void> _pickZone(List<DeliveryZone> zones) async {
    final zone = await showLocationPicker(context, zones, selectedId: _zoneId);
    if (mounted && zone != null) setState(() => _zoneId = zone.id);
  }

  @override
  Widget build(BuildContext context) {
    final branches = ref.watch(branchesProvider);
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                mapController: _map,
                options: MapOptions(
                  initialCenter: _center,
                  initialZoom: _zoom,
                  minZoom: 6,
                  maxZoom: 19,
                  backgroundColor: AppColors.selectedOpt,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                  onPositionChanged: _onMoved,
                  onTap: (_, point) => _goTo(point, zoom: _map.camera.zoom),
                ),
                children: [
                  MapTiles(
                    reset: _retryTiles.stream,
                    onError: () {
                      if (_tilesFailed || !mounted) return;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() => _tilesFailed = true);
                      });
                    },
                  ),
                  MarkerLayer(
                    markers: [
                      for (final branch in branches)
                        if (branch.hasLocation)
                          Marker(
                            point: LatLng(branch.latitude!, branch.longitude!),
                            width: 34,
                            height: 34,
                            child: _BranchDot(name: branch.label),
                          ),
                      if (_me case final me?)
                        Marker(
                          point: me,
                          width: 22,
                          height: 22,
                          child: const _MyDot(),
                        ),
                    ],
                  ),
                ],
              ),
              // Nishonning uchi kartaning aynan o‘rtasida.
              IgnorePointer(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedSlide(
                        duration: Motion.pressScaleDuration,
                        offset: Offset(0, _moving ? -0.22 : 0),
                        child: const MapPin(size: 50),
                      ),
                      const SizedBox(height: 64),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                top: 12,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleIconButton(
                      icon: AppIconKind.back,
                      label: 'Orqaga',
                      elevated: true,
                      onTap: () => goBack(context),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _TownChips(
                        branches: [
                          for (final branch in branches)
                            if (branch.hasLocation) branch,
                        ],
                        onTap: (branch) => _goTo(
                          LatLng(branch.latitude!, branch.longitude!),
                          zoom: 15,
                          picked: false,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_tilesFailed)
                Positioned(
                  left: 24,
                  right: 24,
                  top: 72,
                  child: NoticeBox(
                    text: 'Karta to‘liq yuklanmadi. Internetni tekshiring.',
                    trailing: GestureDetector(
                      onTap: () {
                        setState(() => _tilesFailed = false);
                        _retryTiles.add(null);
                      },
                      child: Text(
                        'Qayta',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.burgundy,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              const Positioned(left: 10, bottom: 10, child: MapCredit()),
              Positioned(
                right: 14,
                bottom: 14,
                child: _LocateButton(busy: _locating, onTap: _locate),
              ),
            ],
          ),
        ),
        BottomActionPanel(child: _panel()),
      ],
    );
  }

  Widget _panel() {
    final branch = ref.watch(branchProvider);
    final settings = ref.watch(settingsProvider);
    final zones = settings.deliveryLocations.isNotEmpty
        ? settings.deliveryLocations
        : branch?.deliveryZones ?? const <DeliveryZone>[];
    final hasZones = zones.isNotEmpty;
    // Joylar ro‘yxati bor filialda chegara shu ro‘yxatning o‘zi.
    final radius = hasZones ? 0 : ref.watch(settingsProvider).deliveryRadiusKm;
    final distance = branch?.distanceTo(_center.latitude, _center.longitude);
    final closer = _closerBranch(branch, distance);
    final tooFar =
        _picked && radius > 0 && distance != null && distance > radius;
    final busy = _moving || _describing;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          !_picked
              ? 'Qayerga yetkazamiz?'
              : busy
              ? 'Joy aniqlanmoqda...'
              : _label ?? _fallbackLabel,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.h2,
        ),
        const SizedBox(height: 3),
        Text(
          !_picked
              ? 'Kartani surib, nishonni uyingiz ustiga qo‘ying'
              : distance == null
              ? 'Nishon uyingiz ustida tursin'
              : '${branch!.label}dan ${formatDistance(distance)}',
          style: AppTypography.caption.copyWith(fontSize: 13),
        ),
        if (_problem case final problem?) ...[
          const SizedBox(height: 10),
          NoticeBox(
            text: problem.message,
            trailing: problem.hasSettings
                ? GestureDetector(
                    onTap: () =>
                        ref.read(locationServiceProvider).openSettings(problem),
                    child: Text(
                      'Ochish',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.burgundy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  )
                : null,
          ),
        ],
        if (tooFar) ...[
          const SizedBox(height: 10),
          NoticeBox(
            color: AppColors.danger,
            background: AppColors.dangerBg,
            text:
                '${branch!.label} $radius km gacha yetkazib beradi. Yaqinroq filialni tanlang.',
          ),
        ],
        if (_picked && !busy && closer != null) ...[
          const SizedBox(height: 10),
          NoticeBox(
            icon: AppIconKind.store,
            text: '${closer.label} bu joyga yaqinroq',
            trailing: GestureDetector(
              onTap: () => changeBranch(context, ref, closer),
              child: Text(
                'Tanlash',
                style: AppTypography.caption.copyWith(
                  color: AppColors.burgundy,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
        if (hasZones) ...[
          const SizedBox(height: 12),
          ZoneRow(
            zone: zones.where((zone) => zone.id == _zoneId).firstOrNull,
            onTap: () => _pickZone(zones),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('courier-note'),
          controller: _note,
          maxLength: 200,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            hintText: 'Kuryerga izoh: uy raqami, mo‘ljal (ixtiyoriy)',
            counterText: '',
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: !_picked || busy || tooFar ? null : _confirm,
          child: const Text('Shu yerga yetkazilsin'),
        ),
      ],
    );
  }

  /// Tanlangan filialdan kamida 1 km yaqinroq, yetkazib beradigan filial.
  Branch? _closerBranch(Branch? current, double? distance) {
    if (current == null || distance == null) return null;
    Branch? best;
    var bestDistance = distance - 1;
    for (final branch in ref.read(branchesProvider)) {
      if (!branch.deliveryEnabled || branch.id == current.id) continue;
      final own = branch.distanceTo(_center.latitude, _center.longitude);
      if (own != null && own < bestDistance) {
        best = branch;
        bestDistance = own;
      }
    }
    return best;
  }
}

class _TownChips extends StatelessWidget {
  const _TownChips({required this.branches, required this.onTap});

  final List<Branch> branches;
  final ValueChanged<Branch> onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: branches.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (context, index) => Center(
        child: Material(
          color: AppColors.card,
          elevation: 3,
          shadowColor: const Color(0x3366001E),
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => onTap(branches[index]),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Text(
                branches[index].name,
                style: AppTypography.caption.copyWith(
                  fontSize: 13,
                  color: AppColors.burgundy,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _LocateButton extends StatelessWidget {
  const _LocateButton({required this.busy, required this.onTap});

  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.burgundy,
    elevation: 5,
    shadowColor: const Color(0x6666001E),
    shape: const StadiumBorder(),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: busy ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 18, 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 21,
              height: 21,
              child: busy
                  ? const CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: AppColors.gold,
                    )
                  : const AppIcon(
                      AppIconKind.target,
                      size: 21,
                      color: AppColors.gold,
                    ),
            ),
            const SizedBox(width: 9),
            Text(
              busy ? 'Izlanmoqda' : 'Mening joyim',
              style: AppTypography.bodyStrong.copyWith(
                color: AppColors.card,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _BranchDot extends StatelessWidget {
  const _BranchDot({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Semantics(
    label: name,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.gold,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.card, width: 2),
        boxShadow: const [BoxShadow(color: Color(0x4066001E), blurRadius: 5)],
      ),
      child: const Center(
        child: AppIcon(AppIconKind.store, size: 17, color: AppColors.burgundy),
      ),
    ),
  );
}

class _MyDot extends StatelessWidget {
  const _MyDot();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xFF2F7BEA),
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.card, width: 3),
      boxShadow: const [BoxShadow(color: Color(0x552F7BEA), blurRadius: 8)],
    ),
  );
}
