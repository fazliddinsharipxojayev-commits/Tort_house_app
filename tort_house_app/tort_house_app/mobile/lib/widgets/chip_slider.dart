import 'package:material_ui/material_ui.dart';

import '../core/theme/colors.dart';
import '../core/theme/motion.dart';
import '../core/theme/typography.dart';
import '../data/models/bakery_models.dart';
import 'app_image.dart';

List<Category> orderHomeCategories(List<Category> categories) {
  int priority(Category category) {
    final name = category.name.toLowerCase();
    if (name.contains('premium')) return 0;
    if (name.contains('bayram')) return 1;
    return 2;
  }

  final indexed =
      [
        for (var index = 0; index < categories.length; index++)
          (category: categories[index], index: index),
      ]..sort((a, b) {
        final byPriority = priority(a.category).compareTo(priority(b.category));
        return byPriority != 0 ? byPriority : a.index.compareTo(b.index);
      });
  return [for (final item in indexed) item.category];
}

class ChipSlider extends StatefulWidget {
  const ChipSlider({
    required this.categories,
    required this.selectedId,
    required this.onSelected,
    super.key,
  });

  final List<Category> categories;
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  State<ChipSlider> createState() => _ChipSliderState();
}

class _ChipSliderState extends State<ChipSlider> {
  static const _height = 36.0;
  static const _thumb = 27.0;

  final _scrollController = ScrollController();
  var _indicatorLeft = 0.0;
  var _indicatorWidth = 0.0;
  var _laidOut = false;
  var _animateIndicator = false;

  List<({String id, String label, String? image})> get _chips => [
    for (final category in orderHomeCategories(widget.categories))
      (id: category.id, label: category.name, image: category.imageKey),
  ];

  @override
  void didUpdateWidget(covariant ChipSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedId != widget.selectedId ||
        oldWidget.categories != widget.categories) {
      _scheduleIndicatorUpdate(scrollToSelection: true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleIndicatorUpdate(scrollToSelection: false);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  static const _labelStyle = TextStyle(
    fontFamily: AppTypography.sans,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );

  List<double> _chipWidths(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final widths = <double>[];
    for (final chip in _chips) {
      final painter = TextPainter(
        text: TextSpan(text: chip.label, style: _labelStyle),
        textDirection: Directionality.of(context),
        textScaler: scaler,
      )..layout();
      widths.add(painter.width + (chip.image == null ? 34 : 26 + _thumb));
      painter.dispose();
    }
    return widths;
  }

  void _scheduleIndicatorUpdate({required bool scrollToSelection}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final chips = _chips;
      final widths = _chipWidths(context);
      final index = chips.indexWhere((chip) => chip.id == widget.selectedId);
      if (index < 0) return;
      final left =
          18.0 +
          widths.take(index).fold<double>(0, (sum, width) => sum + width + 8);
      final shouldAnimate = _laidOut;

      setState(() {
        _indicatorLeft = left;
        _indicatorWidth = widths[index];
        _animateIndicator = shouldAnimate;
        _laidOut = true;
      });

      if (!scrollToSelection || !_scrollController.hasClients) return;
      final target = (left + 18 - 70).clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      );
      if ((target - _scrollController.offset).abs() < 1) return;
      _scrollController.animateTo(
        target,
        duration: Motion.chipScrollDuration,
        curve: Motion.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final chips = _chips;
    final widths = _chipWidths(context);
    final contentWidth =
        36 +
        widths.fold<double>(0, (sum, width) => sum + width) +
        (chips.length - 1) * 8;

    return SizedBox(
      height: _height,
      child: SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: contentWidth,
          height: _height,
          child: Stack(
            children: [
              Row(
                children: [
                  const SizedBox(width: 18),
                  for (var index = 0; index < chips.length; index++)
                    Padding(
                      padding: EdgeInsets.only(
                        right: index == chips.length - 1 ? 0 : 8,
                      ),
                      child: SizedBox(
                        width: widths[index],
                        height: _height,
                        child: DecoratedBox(
                          key: ValueKey('chip-background-${chips[index].id}'),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: AppColors.line),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(width: 18),
                ],
              ),
              if (_indicatorWidth > 0)
                AnimatedPositioned(
                  key: const ValueKey('chip-selection-indicator'),
                  duration: _animateIndicator
                      ? Motion.chipIndicatorDuration
                      : Duration.zero,
                  curve: Motion.slide,
                  left: _indicatorLeft,
                  top: 0,
                  width: _indicatorWidth,
                  height: _height,
                  child: DecoratedBox(
                    key: const ValueKey('chip-selection-indicator-surface'),
                    decoration: BoxDecoration(
                      color: AppColors.burgundy,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
              Row(
                children: [
                  const SizedBox(width: 18),
                  for (var index = 0; index < chips.length; index++)
                    Padding(
                      padding: EdgeInsets.only(
                        right: index == chips.length - 1 ? 0 : 8,
                      ),
                      child: SizedBox(
                        width: widths[index],
                        height: _height,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => widget.onSelected(chips[index].id),
                          child: Semantics(
                            button: true,
                            selected: chips[index].id == widget.selectedId,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (chips[index].image case final image?) ...[
                                  ClipOval(
                                    child: AppImage(
                                      image,
                                      width: _thumb,
                                      height: _thumb,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Flexible(
                                  child: AnimatedDefaultTextStyle(
                                    duration: Motion.chipSelectionDuration,
                                    curve: Motion.ease,
                                    style: _labelStyle.copyWith(
                                      color:
                                          chips[index].id == widget.selectedId
                                          ? Colors.white
                                          : AppColors.ink,
                                    ),
                                    child: Text(
                                      chips[index].label,
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.visible,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(width: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
