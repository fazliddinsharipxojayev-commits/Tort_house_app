import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'effects.dart';

/// Banner ustidagi yengil qor. Banner ekrandan chiqib ketsa, to‘xtab turadi.
class Snowfall extends StatefulWidget {
  const Snowfall({super.key, this.flakes = 30});

  final int flakes;

  @override
  State<Snowfall> createState() => _SnowfallState();
}

class _SnowfallState extends State<Snowfall>
    with SingleTickerProviderStateMixin {
  /// Bannerning balandligi: shuncha surilsa, u ko‘rinmay qoladi.
  static const _hiddenAfter = 330.0;

  final _time = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker(_tick);
  late final List<_Flake> _flakes;
  ScrollPosition? _position;
  var _elapsedBefore = 0.0;

  @override
  void initState() {
    super.initState();
    final random = math.Random(7);
    _flakes = [for (var i = 0; i < widget.flakes; i++) _Flake.random(random)];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_sync);
      _position = position?..addListener(_sync);
    }
    _sync();
  }

  void _sync() {
    final position = _position;
    final hidden =
        position != null &&
        position.hasPixels &&
        position.pixels > _hiddenAfter;
    final run = !hidden && !reduceMotion(context);
    if (run == _ticker.isActive) return;
    if (run) {
      _ticker.start();
    } else {
      _elapsedBefore = _time.value;
      _ticker.stop();
    }
  }

  void _tick(Duration elapsed) =>
      _time.value = _elapsedBefore + elapsed.inMicroseconds / 1e6;

  @override
  void dispose() {
    _position?.removeListener(_sync);
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => reduceMotion(context)
      ? const SizedBox.shrink()
      : IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _SnowPainter(_flakes, _time),
              size: Size.infinite,
            ),
          ),
        );
}

class _Flake {
  const _Flake({
    required this.x,
    required this.start,
    required this.radius,
    required this.speed,
    required this.sway,
    required this.phase,
    required this.opacity,
  });

  factory _Flake.random(math.Random random) {
    // Kattaroq uchqun yaqinroq: tezroq tushadi va yorqinroq ko‘rinadi.
    final near = random.nextDouble();
    return _Flake(
      x: random.nextDouble(),
      start: random.nextDouble(),
      radius: 0.9 + near * 1.9,
      speed: 13 + near * 21,
      sway: 5 + random.nextDouble() * 11,
      phase: random.nextDouble() * math.pi * 2,
      opacity: 0.38 + near * 0.5,
    );
  }

  final double x;
  final double start;
  final double radius;
  final double speed;
  final double sway;
  final double phase;
  final double opacity;
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.flakes, this.time) : super(repaint: time);

  final List<_Flake> flakes;
  final ValueNotifier<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final span = size.height + 12;
    for (final flake in flakes) {
      final y = (flake.start * span + time.value * flake.speed) % span - 6;
      final x =
          flake.x * size.width +
          math.sin(time.value * 0.7 + flake.phase) * flake.sway;
      paint.color = Color.fromRGBO(255, 255, 255, flake.opacity);
      canvas.drawCircle(Offset(x, y), flake.radius, paint);
    }
  }

  @override
  bool shouldRepaint(_SnowPainter oldDelegate) => oldDelegate.flakes != flakes;
}
