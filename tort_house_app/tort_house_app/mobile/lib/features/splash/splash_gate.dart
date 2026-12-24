import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/motion.dart';
import '../../state/app_providers.dart';

const kSkipSplash = bool.fromEnvironment('SKIP_SPLASH', defaultValue: false);

typedef SplashPreloader =
    Future<void> Function(BuildContext context, WidgetRef ref);

const _burgundy = Color(0xFF66001E);
const _gold = Color(0xFFFFCC7F);

const splashSystemUiStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: _burgundy,
  systemNavigationBarIconBrightness: Brightness.light,
);

const appSystemUiStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: Color(0xFFFEFCEF),
  systemNavigationBarIconBrightness: Brightness.dark,
);

double _backOut(double t) {
  final c1 = Motion.splashBackOutC1;
  final c3 = c1 + 1;
  return 1 +
      c3 * math.pow(t - 1, 3).toDouble() +
      c1 * math.pow(t - 1, 2).toDouble();
}

double _inOutQuart(double t) =>
    t < 0.5 ? 8 * t * t * t * t : 1 - math.pow(-2 * t + 2, 4).toDouble() / 2;

class SplashGate extends ConsumerStatefulWidget {
  const SplashGate({required this.child, this.preloader, super.key});

  final Widget child;
  final SplashPreloader? preloader;

  @override
  ConsumerState<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends ConsumerState<SplashGate>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: Motion.splashRevealStart,
  );
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: Motion.splashRing,
  );
  late final AnimationController _reducedFade = AnimationController(
    vsync: this,
    duration: Motion.splashReducedMotionFade,
    value: 1,
  );
  late final Animation<double> _icon = CurvedAnimation(
    parent: _intro,
    curve: Interval(
      Motion.splashIconStart.inMilliseconds /
          Motion.splashRevealStart.inMilliseconds,
      (Motion.splashIconStart.inMilliseconds +
              Motion.splashIconDuration.inMilliseconds) /
          Motion.splashRevealStart.inMilliseconds,
      curve: Motion.splashEaseOutSoft,
    ),
  );
  late final Animation<double> _wordmark = CurvedAnimation(
    parent: _intro,
    curve: Interval(
      Motion.splashWordmarkStart.inMilliseconds /
          Motion.splashRevealStart.inMilliseconds,
      (Motion.splashWordmarkStart.inMilliseconds +
              Motion.splashWordmarkDuration.inMilliseconds) /
          Motion.splashRevealStart.inMilliseconds,
      curve: Motion.splashEaseOutSoft,
    ),
  );
  late final Animation<double> _tagline = CurvedAnimation(
    parent: _intro,
    curve: Interval(
      Motion.splashTaglineStart.inMilliseconds /
          Motion.splashRevealStart.inMilliseconds,
      (Motion.splashTaglineStart.inMilliseconds +
              Motion.splashTaglineDuration.inMilliseconds) /
          Motion.splashRevealStart.inMilliseconds,
      curve: Motion.splashSlide,
    ),
  );

  Timer? _minimumTimer;
  Timer? _maximumTimer;
  Timer? _reducedHoldTimer;
  Timer? _finishTimer;
  bool _done = kSkipSplash;
  bool _revealing = false;
  bool _reducedMotion = false;
  bool _minimumElapsed = false;
  bool _ready = false;
  bool _preloadStarted = false;

  static const _preloadAssets = [
    'assets/images/splash_icon_cream.png',
    'assets/images/splash_wordmark_cream.png',
    'assets/images/splash_tagline_cream.png',
    'assets/images/banner_1.jpg',
    'assets/images/banner_2.jpg',
    'assets/images/banner_3.jpg',
    'assets/images/banner_4.jpg',
    'assets/images/product_bread.jpg',
    'assets/images/product_cheesecake.jpg',
    'assets/images/product_coffee.jpg',
    'assets/images/product_heart_cake.jpg',
    'assets/images/product_pastry.jpg',
    'assets/images/product_tart.jpg',
  ];

  @override
  void initState() {
    super.initState();
    if (_done) {
      SystemChrome.setSystemUIOverlayStyle(appSystemUiStyle);
      return;
    }

    SystemChrome.setSystemUIOverlayStyle(splashSystemUiStyle);
    _reveal.addStatusListener(_handleRevealStatus);
    _reducedFade.addStatusListener(_handleReducedFadeStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_done || _preloadStarted) return;
    _preloadStarted = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _reducedMotion = true;
      _intro.value = 1;
      _reducedHoldTimer = Timer(
        Motion.splashReducedMotionHold,
        _finishReducedMotion,
      );
      return;
    }

    _intro.forward();
    _minimumTimer = Timer(Motion.splashRevealStart, () {
      _minimumElapsed = true;
      _startRevealIfReady();
    });
    _maximumTimer = Timer(Motion.splashPreloadTimeout, _startReveal);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_preload(context));
    });
  }

  Future<void> _preload(BuildContext context) async {
    try {
      final preloader = widget.preloader;
      if (preloader != null) {
        await preloader(context, ref);
      } else {
        await Future.wait([
          for (final asset in _preloadAssets)
            precacheImage(AssetImage(asset), context),
          ref.read(catalogProvider.notifier).refresh(),
        ]);
      }
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'splash preloading',
          context: ErrorDescription('while preparing the first home screen'),
        ),
      );
    }

    if (!mounted || _done) return;
    _ready = true;
    _startRevealIfReady();
  }

  void _startRevealIfReady() {
    if (_ready && _minimumElapsed) _startReveal();
  }

  void _startReveal() {
    if (!mounted || _done || _revealing || _reducedMotion) return;
    _revealing = true;
    _minimumTimer?.cancel();
    _maximumTimer?.cancel();
    _finishTimer = Timer(Motion.splashRing, _finishSplash);
    _reveal.forward();
  }

  void _handleTap() {
    if (_reducedMotion) {
      _reducedHoldTimer?.cancel();
      _finishReducedMotion();
    } else {
      _startReveal();
    }
  }

  void _finishReducedMotion() {
    if (!mounted || _done || !_reducedMotion || _reducedFade.isAnimating) {
      return;
    }
    _reducedFade.reverse();
  }

  void _handleRevealStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    _finishSplash();
  }

  void _finishSplash() {
    if (!mounted || _done) return;
    _finishTimer?.cancel();
    setState(() => _done = true);
    SystemChrome.setSystemUIOverlayStyle(appSystemUiStyle);
  }

  void _handleReducedFadeStatus(AnimationStatus status) {
    if (status != AnimationStatus.dismissed || !mounted || !_reducedMotion) {
      return;
    }
    setState(() => _done = true);
    SystemChrome.setSystemUIOverlayStyle(appSystemUiStyle);
  }

  @override
  void dispose() {
    _minimumTimer?.cancel();
    _maximumTimer?.cancel();
    _reducedHoldTimer?.cancel();
    _finishTimer?.cancel();
    _intro.dispose();
    _reveal.dispose();
    _reducedFade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: widget.child),
        if (_reducedMotion)
          Positioned.fill(
            child: FadeTransition(
              key: const ValueKey('splash-reduced-overlay'),
              opacity: _reducedFade,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _handleTap,
                child: const ColoredBox(
                  color: _burgundy,
                  child: Center(child: _SplashLogo()),
                ),
              ),
            ),
          )
        else
          Positioned.fill(
            child: AnimatedBuilder(
              animation: Listenable.merge([_intro, _reveal]),
              builder: (context, _) => _buildSplash(context),
            ),
          ),
      ],
    );
  }

  Widget _buildSplash(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final center = Offset(size.width / 2, size.height / 2);
    final maximumRadius =
        math.sqrt(center.dx * center.dx + center.dy * center.dy) +
        Motion.splashCornerPadding;
    final elapsedReveal = _reveal.value * Motion.splashRing.inMilliseconds;
    final radius = !_revealing
        ? 0.0
        : elapsedReveal < Motion.splashDotPop.inMilliseconds
        ? Motion.splashDotRadius *
              _backOut(elapsedReveal / Motion.splashDotPop.inMilliseconds)
        : Motion.splashDotRadius +
              (maximumRadius - Motion.splashDotRadius) *
                  _inOutQuart(
                    ((elapsedReveal - Motion.splashDotPop.inMilliseconds) /
                            Motion.splashExpand.inMilliseconds)
                        .clamp(0.0, 1.0),
                  );
    final expansionProgress = !_revealing
        ? 0.0
        : ((elapsedReveal - Motion.splashDotPop.inMilliseconds) /
                  Motion.splashExpand.inMilliseconds)
              .clamp(0.0, 1.0);
    final ringOpacity = !_revealing
        ? 0.0
        : expansionProgress > Motion.splashRingFadeStart
        ? (1 -
                  (expansionProgress - Motion.splashRingFadeStart) /
                      Motion.splashRingFadeDuration)
              .clamp(0.0, 1.0)
        : 1.0;
    final logoOpacity = _revealing
        ? 1 -
              Curves.ease.transform(
                (elapsedReveal / Motion.splashLogoFade.inMilliseconds).clamp(
                  0.0,
                  1.0,
                ),
              )
        : 1.0;

    return GestureDetector(
      key: const ValueKey('splash-overlay'),
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            key: const ValueKey('splash-cover'),
            painter: SplashMaskPainter(center: center, radius: radius),
          ),
          Opacity(
            opacity: logoOpacity,
            child: Center(
              child: _SplashLogo(
                iconProgress: _icon.value,
                wordmarkProgress: _wordmark.value,
                taglineProgress: _tagline.value,
              ),
            ),
          ),
          if (_revealing && radius > 0)
            Positioned(
              left: center.dx - radius,
              top: center.dy - radius,
              width: radius * 2,
              height: radius * 2,
              child: IgnorePointer(
                child: Opacity(
                  opacity: ringOpacity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _gold,
                        width: Motion.splashRingWidth,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SplashLogo extends StatelessWidget {
  const _SplashLogo({
    this.iconProgress = 1,
    this.wordmarkProgress = 1,
    this.taglineProgress = 1,
  });

  final double iconProgress;
  final double wordmarkProgress;
  final double taglineProgress;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Opacity(
        key: const ValueKey('splash-icon-opacity'),
        opacity: iconProgress,
        child: Transform.translate(
          offset: Offset(0, Motion.splashIconRise * (1 - iconProgress)),
          child: Transform.scale(
            scale:
                Motion.splashIconStartScale +
                (1 - Motion.splashIconStartScale) * iconProgress,
            child: Image.asset(
              'assets/images/splash_icon_cream.png',
              key: const ValueKey('splash-icon'),
              width: Motion.splashIconWidth,
              height: Motion.splashIconHeight,
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
      ),
      const SizedBox(height: Motion.splashIconWordmarkGap),
      Opacity(
        key: const ValueKey('splash-wordmark-opacity'),
        opacity: wordmarkProgress,
        child: Transform.translate(
          offset: Offset(0, Motion.splashWordmarkRise * (1 - wordmarkProgress)),
          child: ClipRect(
            child: Align(
              key: const ValueKey('splash-wordmark-reveal'),
              alignment: Alignment.center,
              widthFactor: wordmarkProgress.clamp(0.0, 1.0),
              child: Image.asset(
                'assets/images/splash_wordmark_cream.png',
                key: const ValueKey('splash-wordmark'),
                width: Motion.splashWordmarkWidth,
                height: Motion.splashWordmarkHeight,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: Motion.splashWordmarkTaglineGap),
      Opacity(
        key: const ValueKey('splash-tagline-opacity'),
        opacity: taglineProgress,
        child: ClipRect(
          child: Align(
            key: const ValueKey('splash-tagline-reveal'),
            alignment: Alignment.centerLeft,
            widthFactor: taglineProgress.clamp(0.0, 1.0),
            child: Image.asset(
              'assets/images/splash_tagline_cream.png',
              key: const ValueKey('splash-tagline'),
              width: Motion.splashTaglineWidth,
              height: Motion.splashTaglineHeight,
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
      ),
    ],
  );
}

class SplashMaskPainter extends CustomPainter {
  const SplashMaskPainter({required this.center, required this.radius});

  final Offset center;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final background = Path()..addRect(Offset.zero & size);
    final hole = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    canvas.drawPath(
      Path.combine(PathOperation.difference, background, hole),
      Paint()..color = _burgundy,
    );
  }

  @override
  bool shouldRepaint(covariant SplashMaskPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.center != center;
}
