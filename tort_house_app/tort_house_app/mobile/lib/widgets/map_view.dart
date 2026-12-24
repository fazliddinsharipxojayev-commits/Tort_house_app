import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';

import '../core/config.dart';
import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import '../core/utils/links.dart';
import '../state/app_providers.dart';
import 'app_icons.dart';

/// Testlarda internetsiz ishlashi uchun almashtiriladi.
final mapTileProvider = Provider<TileProvider Function()>(
  (ref) => NetworkTileProvider.new,
);

/// Karta foni. Manzili admin paneldagi sozlamadan olinadi, shuning uchun
/// boshqa karta xizmatiga ilovani yangilamasdan o‘tsa bo‘ladi.
class MapTiles extends ConsumerStatefulWidget {
  const MapTiles({super.key, this.onError, this.reset});

  final VoidCallback? onError;
  final Stream<void>? reset;

  @override
  ConsumerState<MapTiles> createState() => _MapTilesState();
}

class _MapTilesState extends ConsumerState<MapTiles> {
  late final TileProvider _tiles = ref.read(mapTileProvider)();

  @override
  Widget build(BuildContext context) => TileLayer(
    urlTemplate: ref.watch(settingsProvider.select((s) => s.mapTileUrl)),
    userAgentPackageName: AppConfig.packageName,
    tileProvider: _tiles,
    maxNativeZoom: 19,
    reset: widget.reset,
    evictErrorTileStrategy: EvictErrorTileStrategy.notVisibleRespectMargin,
    errorTileCallback: (_, _, _) => widget.onError?.call(),
  );
}

/// Karta mualliflari: OpenStreetMap qoidasiga ko‘ra doim ko‘rinib turishi shart.
class MapCredit extends ConsumerWidget {
  const MapCredit({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => GestureDetector(
    onTap: () =>
        unawaited(Links.open(Uri.https('www.openstreetmap.org', '/copyright'))),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xD9FFFFFF),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        ref.watch(settingsProvider.select((s) => s.mapAttribution)),
        style: AppTypography.label.copyWith(
          color: AppColors.ink,
          letterSpacing: 0,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

/// Tort House belgisi tushirilgan manzil nishoni. Uchi pastki o‘rtada.
class MapPin extends StatelessWidget {
  const MapPin({super.key, this.size = 48, this.icon});

  final double size;
  final AppIconKind? icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size * 1.28,
    child: CustomPaint(
      painter: const _PinPainter(),
      child: Align(
        alignment: const Alignment(0, -0.52),
        child: icon != null
            ? AppIcon(icon!, size: size * 0.46, color: AppColors.gold)
            : Image.asset(
                'assets/images/logo_icon_cream.png',
                width: size * 0.5,
                height: size * 0.44,
                excludeFromSemantics: true,
              ),
      ),
    ),
  );
}

class _PinPainter extends CustomPainter {
  const _PinPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2;
    final path = Path()
      ..moveTo(radius, size.height)
      ..quadraticBezierTo(
        radius * 0.62,
        size.height * 0.82,
        radius * 0.29,
        radius * 1.70,
      )
      ..arcToPoint(
        Offset(size.width - radius * 0.29, radius * 1.70),
        radius: Radius.circular(radius),
        largeArc: true,
      )
      ..quadraticBezierTo(
        radius * 1.38,
        size.height * 0.82,
        radius,
        size.height,
      )
      ..close();
    canvas
      ..drawShadow(path, const Color(0xFF2A0A12), 4, false)
      ..drawPath(path, Paint()..color = AppColors.burgundy);
  }

  @override
  bool shouldRepaint(covariant _PinPainter oldDelegate) => false;
}

/// Bosilmaydigan kichik karta: tanlangan nuqtani ko‘rsatadi.
class MiniMap extends StatelessWidget {
  const MiniMap({
    required this.latitude,
    required this.longitude,
    super.key,
    this.height = 130,
    this.icon,
  });

  final double latitude;
  final double longitude;
  final double height;
  final AppIconKind? icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Stack(
      children: [
        IgnorePointer(
          child: FlutterMap(
            key: ValueKey('$latitude,$longitude'),
            options: MapOptions(
              initialCenter: LatLng(latitude, longitude),
              initialZoom: 16,
              backgroundColor: AppColors.selectedOpt,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.none,
              ),
            ),
            children: const [MapTiles()],
          ),
        ),
        Align(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 46),
            child: MapPin(size: 36, icon: icon),
          ),
        ),
        const Positioned(left: 6, bottom: 6, child: MapCredit()),
      ],
    ),
  );
}
