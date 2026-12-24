import 'package:material_ui/material_ui.dart';

import '../core/theme/colors.dart';
import '../core/theme/motion.dart';
import '../core/utils/money.dart';
import 'app_image.dart';

/// Telefon sozlamasida animatsiya o‘chirilgan bo‘lsa, ilova ham o‘ynatmaydi.
bool reduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);

/// Qiymat o‘zgarganda bir marta «sakraydi»: yurakcha, savat belgisi.
class Pop extends StatefulWidget {
  const Pop({required this.trigger, required this.child, super.key});

  final Object trigger;
  final Widget child;

  @override
  State<Pop> createState() => _PopState();
}

class _PopState extends State<Pop> with SingleTickerProviderStateMixin {
  static final _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.78,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 22,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.78,
        end: 1.24,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 33,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.24,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 45,
    ),
  ]);

  late final _controller = AnimationController(
    vsync: this,
    duration: Motion.popDuration,
    value: 1,
  );

  @override
  void didUpdateWidget(covariant Pop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger && !reduceMotion(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale.animate(_controller), child: widget.child);
}

/// Son almashganda yangisi ko‘payishda pastdan, kamayishda yuqoridan chiqadi.
class RollingNumber extends StatefulWidget {
  const RollingNumber(this.value, {super.key, this.style});

  final int value;
  final TextStyle? style;

  @override
  State<RollingNumber> createState() => _RollingNumberState();
}

class _RollingNumberState extends State<RollingNumber> {
  var _up = true;

  @override
  void didUpdateWidget(covariant RollingNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _up = widget.value > oldWidget.value;
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: reduceMotion(context) ? Duration.zero : Motion.countDuration,
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    transitionBuilder: (child, animation) {
      final incoming = child.key == ValueKey(widget.value);
      final from = (_up == incoming) ? 0.7 : -0.7;
      return FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: Offset(0, from),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      );
    },
    child: Text(
      '${widget.value}',
      key: ValueKey(widget.value),
      style: widget.style,
    ),
  );
}

/// Summa eskisidan yangisiga sanab boradi, sakrab almashmaydi.
class AnimatedMoney extends StatelessWidget {
  const AnimatedMoney(
    this.amount, {
    super.key,
    this.style,
    this.prefix = '',
    this.textAlign,
  });

  final int amount;
  final TextStyle? style;
  final String prefix;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: amount.toDouble()),
    duration: reduceMotion(context) ? Duration.zero : Motion.moneyDuration,
    curve: Curves.easeOutCubic,
    builder: (_, value, _) => Text(
      '$prefix${formatMoney(value.round())}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
      semanticsLabel: '$prefix${formatMoney(amount)}',
      style: style,
    ),
  );
}

/// Rasm yuklanguncha ustidan yorug‘lik o‘tib turadi.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key});

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Motion.shimmerDuration,
  );
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || reduceMotion(context)) return;
    _started = true;
    // Internet yo‘q bo‘lsa cheksiz aylanib batareyani yemaydi.
    _controller.repeat(count: 12);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (_, _) {
      final x = -2 + 4 * _controller.value;
      return DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.selectedOpt,
          gradient: LinearGradient(
            begin: Alignment(x - 1, -0.4),
            end: Alignment(x + 1, 0.4),
            colors: const [
              AppColors.selectedOpt,
              Color(0xFFFFFDF8),
              AppColors.selectedOpt,
            ],
          ),
        ),
      );
    },
  );
}

/// Mahsulot rasmi kartadan sahifaga o‘zi kattalashib o‘tadi va qaytadi.
///
/// Kartadagi rasm faqat bosilganda ishga tushadi ([arm]): shu mahsulot boshqa
/// sahifadagi qatorda ham tursa, u yerga uchib ketmaydi.
class PhotoHero extends StatefulWidget {
  const PhotoHero({
    required this.productId,
    required this.image,
    required this.child,
    super.key,
    this.always = false,
  });

  final String productId;
  final String image;
  final Widget child;

  /// Mahsulot sahifasining o‘zida doim yoqiq.
  final bool always;

  static void arm(BuildContext photo) =>
      photo.findAncestorStateOfType<_PhotoHeroState>()?._arm();

  @override
  State<PhotoHero> createState() => _PhotoHeroState();
}

class _PhotoHeroState extends State<PhotoHero> {
  late var _armed = widget.always;

  void _arm() {
    if (!_armed) setState(() => _armed = true);
  }

  @override
  Widget build(BuildContext context) => HeroMode(
    enabled: _armed && !reduceMotion(context),
    child: Hero(
      tag: 'photo-${widget.productId}',
      flightShuttleBuilder: (_, animation, _, _, _) => AnimatedBuilder(
        animation: animation,
        builder: (_, child) => ClipRRect(
          borderRadius: BorderRadius.circular(
            16 * (1 - animation.value.clamp(0.0, 1.0)),
          ),
          child: child,
        ),
        child: AppImage(widget.image),
      ),
      child: widget.child,
    ),
  );
}

/// «+» bosilganda mahsulot rasmi pastki menyudagi savatga uchib tushadi.
abstract final class CartFlight {
  static BuildContext? _bag;
  static var _airborne = 0;

  /// Har qo‘nishda oshadi: savat belgisi shunda «sakraydi».
  static final landings = ValueNotifier<int>(0);

  static bool get airborne => _airborne > 0;

  static void attachBag(BuildContext bag) => _bag = bag;

  static void detachBag(BuildContext bag) {
    if (identical(_bag, bag)) _bag = null;
  }

  /// `false`: ekranda savat belgisi yo‘q yoki animatsiya o‘chirilgan.
  static bool launch(BuildContext photo, String image) {
    final bag = _bag;
    if (bag == null || !bag.mounted || reduceMotion(photo)) return false;
    final overlay = Overlay.maybeOf(photo, rootOverlay: true);
    if (overlay == null) return false;
    final from = _rectOf(photo, overlay);
    final to = _rectOf(bag, overlay);
    if (from == null || to == null) return false;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _FlyingPhoto(
        image: image,
        from: from,
        to: to,
        onLanded: () {
          entry.remove();
          landings.value++;
        },
      ),
    );
    overlay.insert(entry);
    _airborne++;
    return true;
  }

  static Rect? _rectOf(BuildContext context, OverlayState overlay) {
    final box = context.findRenderObject();
    final root = overlay.context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(Offset.zero, ancestor: root) & box.size;
  }
}

class _FlyingPhoto extends StatefulWidget {
  const _FlyingPhoto({
    required this.image,
    required this.from,
    required this.to,
    required this.onLanded,
  });

  final String image;
  final Rect from;
  final Rect to;
  final VoidCallback onLanded;

  @override
  State<_FlyingPhoto> createState() => _FlyingPhotoState();
}

class _FlyingPhotoState extends State<_FlyingPhoto>
    with SingleTickerProviderStateMixin {
  static const _landingSize = 26.0;

  late final _controller = AnimationController(
    vsync: this,
    duration: Motion.cartFlightDuration,
  );
  var _done = false;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      _finish();
      widget.onLanded();
    });
    _controller.forward();
  }

  void _finish() {
    if (_done) return;
    _done = true;
    CartFlight._airborne--;
  }

  @override
  void dispose() {
    _finish();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.from.center;
    final end = widget.to.center;
    // Rasm avval biroz ko‘tariladi, keyin yoy bo‘ylab savatga tushadi.
    final bend = Offset(start.dx + (end.dx - start.dx) * 0.2, start.dy - 46);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        child: AppImage(widget.image),
        builder: (_, child) {
          final t = Motion.cartFlightCurve.transform(_controller.value);
          final centre =
              start * ((1 - t) * (1 - t)) +
              bend * (2 * t * (1 - t)) +
              end * (t * t);
          final shrink = Motion.sizeCurve.transform(_controller.value);
          final size =
              widget.from.shortestSide +
              (_landingSize - widget.from.shortestSide) * shrink;
          final opacity = ((1 - _controller.value) / 0.12).clamp(0.0, 1.0);
          return Stack(
            children: [
              Positioned.fromRect(
                rect: Rect.fromCenter(
                  center: centre,
                  width: size,
                  height: size,
                ),
                child: Opacity(
                  opacity: opacity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        18 + (size / 2 - 18) * shrink,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x4066001E),
                          blurRadius: 14,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        18 + (size / 2 - 18) * shrink,
                      ),
                      child: child,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Pastdan chiqadigan panel (savat summasi) sakrab emas, sirg‘alib keladi.
class SlideInBar extends StatelessWidget {
  const SlideInBar({required this.visible, required this.child, super.key});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: reduceMotion(context)
        ? const Duration(milliseconds: 1)
        : Motion.chipSelectionDuration,
    curve: Motion.slide,
    alignment: Alignment.topCenter,
    child: visible ? child : const SizedBox(width: double.infinity),
  );
}
