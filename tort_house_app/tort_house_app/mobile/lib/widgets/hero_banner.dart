import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/route_observer.dart';
import '../core/theme/colors.dart';
import '../core/theme/motion.dart';
import '../core/theme/typography.dart';
import '../core/utils/dates.dart';
import '../data/models/bakery_models.dart' as models;
import 'app_image.dart';
import 'snowfall.dart';

class HeroBanner extends ConsumerStatefulWidget {
  const HeroBanner({required this.banners, required this.onBrowse, super.key});

  final List<models.HeroBanner> banners;
  final VoidCallback onBrowse;

  @override
  ConsumerState<HeroBanner> createState() => _HeroBannerState();
}

class _HeroBannerState extends ConsumerState<HeroBanner>
    with RouteAware, WidgetsBindingObserver {
  Timer? _timer;
  Timer? _titleTimer;
  ModalRoute<dynamic>? _route;
  var _currentPage = 0;
  var _titlePage = 0;
  var _titleTransitionId = 0;
  var _routeVisible = true;
  var _appResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (_route != route) {
      if (_route != null) appRouteObserver.unsubscribe(this);
      _route = route;
      if (route != null) appRouteObserver.subscribe(this, route);
    }
    _routeVisible = route?.isCurrent ?? true;
    _precacheBanners();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant HeroBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banners != widget.banners) {
      if (widget.banners.isEmpty) {
        _currentPage = 0;
        _titlePage = 0;
      } else if (_currentPage >= widget.banners.length) {
        _currentPage = 0;
        _titlePage = 0;
      }
      _precacheBanners();
      _syncTimer();
    }
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _titleTimer?.cancel();
    super.dispose();
  }

  @override
  void didPush() {
    _routeVisible = true;
    _syncTimer();
  }

  @override
  void didPopNext() {
    _routeVisible = true;
    _syncTimer();
  }

  @override
  void didPushNext() {
    _routeVisible = false;
    _syncTimer();
  }

  @override
  void didPop() {
    _routeVisible = false;
    _syncTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    _syncTimer();
  }

  void _precacheBanners() {
    for (final banner in widget.banners) {
      precacheImage(
        AppImage.provider(banner.imageKey),
        context,
        onError: (_, _) {},
      );
    }
  }

  void _syncTimer() {
    final shouldRun = _routeVisible && _appResumed && widget.banners.length > 1;
    if (!shouldRun) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    if (_timer != null) return;

    _timer = Timer.periodic(Motion.heroAutoAdvance, (_) {
      _setPage((_currentPage + 1) % widget.banners.length);
    });
  }

  void _setPage(int index) {
    if (index == _currentPage || index < 0 || index >= widget.banners.length) {
      return;
    }

    setState(() {
      _currentPage = index;
      _titlePage = -1;
    });
    _titleTimer?.cancel();
    final transition = ++_titleTransitionId;
    _titleTimer = Timer(Motion.heroTextDelay, () {
      if (!mounted || transition != _titleTransitionId) return;
      setState(() => _titlePage = index);
    });
  }

  void _showPrevious() {
    if (widget.banners.length < 2) return;
    _setPage(
      (_currentPage - 1 + widget.banners.length) % widget.banners.length,
    );
  }

  void _showNext() {
    if (widget.banners.length < 2) return;
    _setPage((_currentPage + 1) % widget.banners.length);
  }

  @override
  Widget build(BuildContext context) {
    final layers = [
      for (var index = 0; index < widget.banners.length; index++)
        if (index != _currentPage) index,
      if (widget.banners.isNotEmpty) _currentPage,
    ];

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: 250,
          child: LayoutBuilder(
            builder: (context, constraints) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (velocity < -100) _showNext();
                if (velocity > 100) _showPrevious();
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  for (final index in layers)
                    _HeroImageLayer(
                      key: ValueKey('hero-image-${widget.banners[index].id}'),
                      banner: widget.banners[index],
                      active: index == _currentPage,
                    ),
                  const Positioned.fill(child: _HeroOverlay()),
                  if (isSnowSeason(tashkentNow()))
                    const Positioned.fill(child: Snowfall()),
                  for (var index = 0; index < widget.banners.length; index++)
                    Positioned(
                      left: 18,
                      top: 22,
                      width: (constraints.maxWidth - 36) * 0.86,
                      height: 64,
                      child: AnimatedSlide(
                        offset: index == _titlePage
                            ? Offset.zero
                            : const Offset(0, -20 / 64),
                        duration: Motion.heroTextDuration,
                        curve: Motion.ease,
                        child: AnimatedOpacity(
                          opacity: index == _titlePage ? 1 : 0,
                          duration: Motion.heroTextDuration,
                          curve: Motion.ease,
                          child: Text(
                            widget.banners[index].title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.h1.copyWith(
                              color: Colors.white,
                              fontSize: 25,
                              height: 1.08,
                              shadows: const [
                                Shadow(
                                  color: Color(0x8C000000),
                                  blurRadius: 10,
                                  offset: Offset(0, 2),
                                ),
                                Shadow(
                                  color: Color(0x99000000),
                                  blurRadius: 2,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: 18,
                    bottom: 20,
                    child: Row(
                      children: [
                        SizedBox(
                          height: 40,
                          child: TextButton(
                            onPressed: widget.onBrowse,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.burgundy,
                              backgroundColor: AppColors.gold,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                              shadowColor: const Color(0x59000000),
                              elevation: 4,
                            ),
                            child: const Text(
                              'Shirinliklarni ko‘rish',
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        for (
                          var index = 0;
                          index < widget.banners.length;
                          index++
                        )
                          Padding(
                            padding: EdgeInsets.only(
                              right: index == widget.banners.length - 1 ? 0 : 6,
                            ),
                            child: GestureDetector(
                              key: ValueKey('hero-dot-$index'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _setPage(index),
                              child: AnimatedOpacity(
                                opacity: index == _currentPage ? 1 : 0.5,
                                duration: Motion.heroDotOpacityDuration,
                                curve: Motion.ease,
                                // Nuqta kichik, bosiladigan joyi kattaroq.
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                    horizontal: 1,
                                  ),
                                  child: AnimatedContainer(
                                    duration: Motion.heroDotDuration,
                                    curve: Motion.slide,
                                    width: index == _currentPage ? 22 : 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.all(
                                        Radius.circular(4),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroImageLayer extends StatelessWidget {
  const _HeroImageLayer({
    required this.banner,
    required this.active,
    super.key,
  });

  final models.HeroBanner banner;
  final bool active;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: AnimatedOpacity(
      opacity: active ? 1 : 0,
      duration: Motion.heroCrossfadeDuration,
      curve: Motion.ease,
      child: TweenAnimationBuilder<double>(
        key: ValueKey('${banner.id}-$active'),
        tween: Tween<double>(begin: active ? 1.05 : 1, end: active ? 1 : 1.05),
        duration: Motion.heroZoomDuration,
        curve: Motion.heroZoomCurve,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: AppImage(
          banner.imageKey,
          alignment: Alignment(0, banner.imagePositionY),
        ),
      ),
    ),
  );
}

class _HeroOverlay extends StatelessWidget {
  const _HeroOverlay();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0, 0.38, 0.62],
        colors: [Color(0x8C000000), Color(0x38000000), Color(0x00000000)],
      ),
    ),
  );
}
