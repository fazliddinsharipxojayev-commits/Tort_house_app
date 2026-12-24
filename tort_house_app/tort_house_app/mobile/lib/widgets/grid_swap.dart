import 'package:material_ui/material_ui.dart';

import '../core/theme/motion.dart';

class GridSwap extends StatefulWidget {
  const GridSwap({required this.categoryId, required this.child, super.key});

  final String categoryId;
  final Widget child;

  @override
  State<GridSwap> createState() => _GridSwapState();
}

class _GridSwapState extends State<GridSwap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Motion.gridSwapDuration,
      value: 1,
    );
    _animation = CurvedAnimation(parent: _controller, curve: Motion.ease);
  }

  @override
  void didUpdateWidget(covariant GridSwap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.categoryId != widget.categoryId) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _animation,
    child: widget.child,
    builder: (context, child) => Opacity(
      opacity: _animation.value,
      child: Transform.translate(
        offset: Offset(0, 12 * (1 - _animation.value)),
        child: child,
      ),
    ),
  );
}
