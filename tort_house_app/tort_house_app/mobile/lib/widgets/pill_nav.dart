import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/colors.dart';
import '../core/theme/dimens.dart';
import '../core/theme/motion.dart';
import '../state/app_providers.dart';
import 'app_icons.dart';
import 'effects.dart';

class PillNav extends ConsumerStatefulWidget {
  const PillNav({required this.location, super.key});

  final String location;

  @override
  ConsumerState<PillNav> createState() => _PillNavState();
}

class _PillNavState extends ConsumerState<PillNav> {
  static const _icons = [
    AppIconKind.home,
    AppIconKind.search,
    AppIconKind.bag,
    AppIconKind.gift,
    AppIconKind.user,
  ];
  static const _labels = ['Asosiy', 'Menyu', '', 'Aksiya', 'Profil'];
  static const _paths = ['/', '/menu', '/cart', '/promos', '/profile'];
  static const _edge = 14.0;
  static const _iconSize = 22.0;
  static const _itemPadding = 10.0;
  static const _iconLabelGap = 8.0;

  final _trackKey = GlobalKey();
  List<double> _tabHitCenters = const [];
  int? _dragIndex;

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _dragIndex ?? _selectedIndex(widget.location);
    final itemCount = ref.watch(cartItemCountProvider);
    final labelStyle = TextStyle(
      fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w800,
      color: AppColors.burgundy,
    );
    final widths = List<double>.generate(_labels.length, (index) {
      if (index == 2) return index == selectedIndex ? 112 : 40;
      if (index != selectedIndex) return _iconSize;
      final painter = TextPainter(
        text: TextSpan(text: _labels[index], style: labelStyle),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      return painter.width + _iconSize + _iconLabelGap + 2 * _itemPadding;
    });

    return RepaintBoundary(
      child: Container(
        key: const ValueKey('pill-nav-background'),
        height: AppDimens.navHeight,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, AppDimens.navBottomSpace),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: AppColors.line),
          boxShadow: const [
            BoxShadow(
              color: Color(0x3066001E),
              blurRadius: 30,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) =>
              _navigateToNearest(context, details.globalPosition),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final trackWidth = constraints.maxWidth;
                final leftMargin = selectedIndex == 0 ? 0.0 : _edge;
                final rightMargin = selectedIndex == _labels.length - 1
                    ? 0.0
                    : _edge;
                final totalWidth = widths.fold<double>(0, (a, b) => a + b);
                final gap =
                    ((trackWidth - totalWidth - leftMargin - rightMargin) /
                            (_labels.length - 1))
                        .clamp(0.0, double.infinity);
                final positions = <double>[];
                var left = leftMargin;
                for (var index = 0; index < widths.length; index++) {
                  positions.add(left);
                  left += widths[index] + gap;
                }
                _tabHitCenters = List<double>.unmodifiable([
                  for (var index = 0; index < widths.length; index++)
                    (positions[index] -
                            (index == 0 ? 0 : gap / 2) +
                            positions[index] +
                            widths[index] +
                            (index == _labels.length - 1 ? 0 : gap / 2)) /
                        2,
                ]);

                return Stack(
                  key: _trackKey,
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedPositioned(
                      key: const ValueKey('nav-selection-pill'),
                      duration: Motion.navIndicatorDuration,
                      curve: Motion.slide,
                      left: positions[selectedIndex],
                      top: 6,
                      bottom: 6,
                      width: widths[selectedIndex],
                      child: DecoratedBox(
                        key: const ValueKey('nav-selection-pill-surface'),
                        decoration: BoxDecoration(
                          color: AppColors.sand,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    for (var index = 0; index < _labels.length; index++)
                      AnimatedPositioned(
                        key: ValueKey('nav-tab-$index'),
                        duration: Motion.navIndicatorDuration,
                        curve: Motion.slide,
                        left: positions[index] - (index == 0 ? 0 : gap / 2),
                        top: 0,
                        bottom: 0,
                        width:
                            widths[index] +
                            (index == 0 ? 0 : gap / 2) +
                            (index == _labels.length - 1 ? 0 : gap / 2),
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: index == 0 ? 0 : gap / 2,
                            right: index == _labels.length - 1 ? 0 : gap / 2,
                          ),
                          child: _buildTab(
                            context: context,
                            index: index,
                            active: index == selectedIndex,
                            itemCount: itemCount,
                          ),
                        ),
                      ),
                    AnimatedPositioned(
                      key: const ValueKey('active-nav-drag-target'),
                      duration: Motion.navIndicatorDuration,
                      curve: Motion.slide,
                      left:
                          positions[selectedIndex] -
                          (selectedIndex == 0 ? 0 : gap / 2),
                      top: 0,
                      bottom: 0,
                      width:
                          widths[selectedIndex] +
                          (selectedIndex == 0 ? 0 : gap / 2) +
                          (selectedIndex == _labels.length - 1 ? 0 : gap / 2),
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onHorizontalDragStart: (_) =>
                            setState(() => _dragIndex = selectedIndex),
                        onHorizontalDragUpdate: _updateDrag,
                        onHorizontalDragEnd: (_) =>
                            _finishDrag(context, selectedIndex),
                        onHorizontalDragCancel: () =>
                            setState(() => _dragIndex = null),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTab({
    required BuildContext context,
    required int index,
    required bool active,
    required int itemCount,
  }) {
    return Semantics(
      button: true,
      selected: active,
      excludeSemantics: true,
      label: index == 2 ? 'Savat' : _labels[index],
      onTap: () => _navigate(context, index),
      child: Material(
        color: Colors.transparent,
        child: Center(
          key: ValueKey('nav-geometry-$index'),
          child: _TabContents(
            index: index,
            label: _labels[index],
            icon: _icons[index],
            active: active,
            itemCount: itemCount,
          ),
        ),
      ),
    );
  }

  void _updateDrag(DragUpdateDetails details) {
    final renderObject = _trackKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || renderObject.size.width == 0) return;

    final localX = renderObject.globalToLocal(details.globalPosition).dx;
    final index = (localX / (renderObject.size.width / _labels.length))
        .floor()
        .clamp(0, _labels.length - 1);
    if (index != _dragIndex) setState(() => _dragIndex = index);
  }

  void _finishDrag(BuildContext context, int selectedIndex) {
    final targetIndex = _dragIndex ?? selectedIndex;
    setState(() => _dragIndex = null);
    _navigate(context, targetIndex);
  }

  void _navigate(BuildContext context, int index) {
    // Kategoriya ichida «Menyu» bosilsa, menyuning o‘ziga qaytadi.
    if (widget.location == _paths[index]) return;
    if (index == 2) {
      context.push(_paths[index]);
    } else {
      context.go(_paths[index]);
    }
  }

  void _navigateToNearest(BuildContext context, Offset globalPosition) {
    final renderObject = _trackKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || _tabHitCenters.isEmpty) return;

    final localX = renderObject.globalToLocal(globalPosition).dx;
    var index = 0;
    var nearestDistance = (localX - _tabHitCenters.first).abs();
    for (var candidate = 1; candidate < _tabHitCenters.length; candidate++) {
      final distance = (localX - _tabHitCenters[candidate]).abs();
      if (distance < nearestDistance) {
        nearestDistance = distance;
        index = candidate;
      }
    }
    _navigate(context, index);
  }

  int _selectedIndex(String path) {
    if (path == '/menu' ||
        path.startsWith('/categories/') ||
        path.startsWith('/products/')) {
      return 1;
    }
    if (path == '/cart') return 2;
    if (path == '/promos') return 3;
    if (path == '/profile') return 4;
    return 0;
  }
}

class _TabContents extends StatefulWidget {
  const _TabContents({
    required this.index,
    required this.label,
    required this.icon,
    required this.active,
    required this.itemCount,
  });

  final int index;
  final String label;
  final AppIconKind icon;
  final bool active;
  final int itemCount;

  @override
  State<_TabContents> createState() => _TabContentsState();
}

class _TabContentsState extends State<_TabContents>
    with TickerProviderStateMixin {
  static const _iconSize = 22.0;
  static const _itemPadding = 10.0;
  static const _iconLabelGap = 8.0;

  late final AnimationController _labelController;
  late final AnimationController _fadeController;
  Timer? _labelDelay;
  Timer? _fadeDelay;

  bool get _hasLabel => widget.index != 2 && widget.label.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final initialValue = widget.active && _hasLabel ? 1.0 : 0.0;
    _labelController = AnimationController(
      vsync: this,
      duration: Motion.navLabelDuration,
      value: initialValue,
    );
    _fadeController = AnimationController(
      vsync: this,
      duration: Motion.navLabelFadeDuration,
      value: initialValue,
    );
  }

  @override
  void didUpdateWidget(covariant _TabContents oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active == widget.active || !_hasLabel) return;
    _labelDelay?.cancel();
    _fadeDelay?.cancel();
    if (widget.active) {
      _labelDelay = Timer(Motion.navLabelDelay, _labelController.forward);
      _fadeDelay = Timer(Motion.navLabelFadeDelay, _fadeController.forward);
    } else {
      _labelController.reverse();
      _fadeController.reverse();
    }
  }

  @override
  void dispose() {
    _labelDelay?.cancel();
    _fadeDelay?.cancel();
    _labelController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([_labelController, _fadeController]),
    builder: (context, _) {
      if (widget.index == 2) return _buildBag();
      final progress = Motion.slide.transform(_labelController.value);
      final fade = Motion.ease.transform(_fadeController.value);
      final labelStyle = TextStyle(
        color: AppColors.burgundy,
        fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w800,
      );
      final textPainter = TextPainter(
        text: TextSpan(text: widget.label, style: labelStyle),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();

      return LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : double.infinity;
          const iconWidth = _iconSize;
          final fitProgress = availableWidth.isFinite
              ? ((availableWidth - iconWidth - 2) /
                        (textPainter.width + _iconLabelGap + 2 * _itemPadding))
                    .clamp(0.0, 1.0)
              : 1.0;
          final labelProgress = progress < fitProgress ? progress : fitProgress;

          final contentWidth = availableWidth < iconWidth
              ? iconWidth
              : availableWidth;
          return OverflowBox(
            alignment: Alignment.center,
            minWidth: iconWidth,
            maxWidth: contentWidth,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: _itemPadding * labelProgress,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    key: ValueKey('nav-icon-box-${widget.index}'),
                    width: iconWidth,
                    height: iconWidth,
                    child: AppIcon(
                      widget.icon,
                      size: iconWidth,
                      color: widget.active
                          ? AppColors.burgundy
                          : AppColors.muted,
                    ),
                  ),
                  if (_hasLabel) ...[
                    SizedBox(width: _iconLabelGap * labelProgress),
                    ClipRect(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: labelProgress,
                        child: Transform.translate(
                          offset: Offset(-12 * (1 - labelProgress), 0),
                          child: Opacity(
                            opacity: fade,
                            child: Text(
                              widget.label,
                              maxLines: 1,
                              style: labelStyle,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    },
  );

  Widget _buildBag() => Center(child: _Bag(itemCount: widget.itemCount));
}

/// Savat belgisi: mahsulot rasmi uchib tushganda soni oshadi va sakraydi.
class _Bag extends StatefulWidget {
  const _Bag({required this.itemCount});

  final int itemCount;

  @override
  State<_Bag> createState() => _BagState();
}

class _BagState extends State<_Bag> {
  late var _shown = widget.itemCount;
  var _bounce = 0;

  @override
  void initState() {
    super.initState();
    CartFlight.attachBag(context);
    CartFlight.landings.addListener(_landed);
  }

  @override
  void didUpdateWidget(covariant _Bag oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.itemCount == widget.itemCount) return;
    final more = widget.itemCount > _shown;
    if (more && CartFlight.airborne) return;
    _shown = widget.itemCount;
    if (more) _bounce++;
  }

  @override
  void dispose() {
    CartFlight.landings.removeListener(_landed);
    CartFlight.detachBag(context);
    super.dispose();
  }

  void _landed() => setState(() {
    _shown = widget.itemCount;
    _bounce++;
  });

  @override
  Widget build(BuildContext context) => Pop(
    trigger: _bounce,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.burgundy,
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: AppIcon(
              AppIconKind.bag,
              key: ValueKey('nav-icon-box-2'),
              size: 22,
              color: Colors.white,
            ),
          ),
        ),
        if (_shown > 0)
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: const BoxDecoration(
                color: AppColors.gold,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                '$_shown',
                style: const TextStyle(
                  color: AppColors.burgundy,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
