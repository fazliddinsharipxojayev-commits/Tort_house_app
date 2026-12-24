import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/colors.dart';
import '../core/theme/motion.dart';
import 'effects.dart';

/// Buyurtma yuborilganda bir marta: belgi chiziladi va lentachalar sochiladi.
class Celebration extends StatefulWidget {
  const Celebration({required this.child, super.key});

  /// Belgining ostidagi matn.
  final Widget child;

  @override
  State<Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<Celebration>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Motion.celebrationDuration,
  );
  late final List<_Ribbon> _ribbons;
  var _started = false;

  @override
  void initState() {
    super.initState();
    final random = math.Random(11);
    _ribbons = [for (var i = 0; i < 34; i++) _Ribbon.random(random, i)];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _controller.value = 1;
      return;
    }
    HapticFeedback.mediumImpact();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final badge = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.2, curve: Curves.easeOutBack),
    );
    final tick = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.12, 0.3, curve: Curves.easeOutCubic),
    );
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _RibbonPainter(_ribbons, _controller)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
          child: Column(
            children: [
              ScaleTransition(
                scale: badge,
                child: Container(
                  width: 66,
                  height: 66,
                  decoration: const BoxDecoration(
                    color: AppColors.gold,
                    shape: BoxShape.circle,
                  ),
                  child: CustomPaint(painter: _TickPainter(tick)),
                ),
              ),
              const SizedBox(height: 14),
              widget.child,
            ],
          ),
        ),
      ],
    );
  }
}

class _TickPainter extends CustomPainter {
  _TickPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.3, size.height * 0.52)
      ..lineTo(size.width * 0.45, size.height * 0.66)
      ..lineTo(size.width * 0.72, size.height * 0.37);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress.value),
      Paint()
        ..color = AppColors.burgundy
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TickPainter oldDelegate) => false;
}

class _Ribbon {
  const _Ribbon({
    required this.angle,
    required this.reach,
    required this.spin,
    required this.width,
    required this.color,
    required this.delay,
  });

  factory _Ribbon.random(math.Random random, int index) => _Ribbon(
    // Yuqoriga va ikki yonga sochiladi.
    angle: -math.pi / 2 + (random.nextDouble() - 0.5) * math.pi * 1.5,
    reach: 70 + random.nextDouble() * 130,
    spin: (random.nextDouble() - 0.5) * 16,
    width: 4 + random.nextDouble() * 3,
    color: const [
      AppColors.gold,
      AppColors.sand,
      AppColors.blush,
      AppColors.card,
    ][index % 4],
    delay: random.nextDouble() * 0.08,
  );

  final double angle;
  final double reach;
  final double spin;
  final double width;
  final Color color;
  final double delay;
}

class _RibbonPainter extends CustomPainter {
  _RibbonPainter(this.ribbons, this.progress) : super(repaint: progress);

  final List<_Ribbon> ribbons;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress.value == 0 || progress.value == 1) return;
    final origin = Offset(size.width / 2, 57);
    final paint = Paint();
    for (final ribbon in ribbons) {
      final t = ((progress.value - 0.1 - ribbon.delay) / 0.82).clamp(0.0, 1.0);
      if (t == 0 || t == 1) continue;
      final burst = Curves.easeOutQuart.transform(t);
      final centre =
          origin +
          Offset(
            math.cos(ribbon.angle) * ribbon.reach * burst,
            math.sin(ribbon.angle) * ribbon.reach * 0.62 * burst + 190 * t * t,
          );
      final turn = ribbon.spin * t;
      paint.color = ribbon.color.withValues(
        alpha: t < 0.65 ? 1 : (1 - t) / 0.35,
      );
      canvas
        ..save()
        ..translate(centre.dx, centre.dy)
        ..rotate(turn)
        // Lenta o‘z o‘qi atrofida aylanib, goh keng, goh ingichka ko‘rinadi.
        ..scale(1, 0.35 + 0.65 * math.cos(turn * 1.7).abs())
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: ribbon.width,
              height: ribbon.width * 2.1,
            ),
            const Radius.circular(1.5),
          ),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_RibbonPainter oldDelegate) => false;
}
