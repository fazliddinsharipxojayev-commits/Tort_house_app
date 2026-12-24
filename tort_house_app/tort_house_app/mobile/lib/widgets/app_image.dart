import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/colors.dart';
import 'app_icons.dart';
import 'effects.dart';

/// Ilova ichidagi rasm yoki admin paneldan yuklangan (internetdagi) rasm.
class AppImage extends StatelessWidget {
  const AppImage(
    this.source, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.alignment = Alignment.center,
    this.semanticLabel,
  });

  final String source;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Alignment alignment;
  final String? semanticLabel;

  static bool _isNetwork(String source) =>
      source.startsWith('https://') || source.startsWith('http://');

  /// `product_tart` → `assets/images/product_tart.jpg`
  static String assetPath(String source) {
    if (source.startsWith('assets/')) return source;
    return source.contains('.')
        ? 'assets/images/$source'
        : 'assets/images/$source.jpg';
  }

  static ImageProvider<Object> provider(String source) => _isNetwork(source)
      ? CachedNetworkImageProvider(source)
      : AssetImage(assetPath(source)) as ImageProvider<Object>;

  @override
  Widget build(BuildContext context) {
    if (source.trim().isEmpty) return _placeholder();
    if (!_isNetwork(source)) {
      return Image.asset(
        assetPath(source),
        fit: fit,
        width: width,
        height: height,
        alignment: alignment,
        semanticLabel: semanticLabel,
        excludeFromSemantics: semanticLabel == null,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return CachedNetworkImage(
      imageUrl: source,
      fit: fit,
      width: width,
      height: height,
      alignment: alignment,
      // Katta rasmlar telefon xotirasini to‘ldirmasin.
      memCacheWidth: 900,
      fadeInDuration: const Duration(milliseconds: 200),
      placeholder: (_, _) =>
          SizedBox(width: width, height: height, child: const Shimmer()),
      errorWidget: (_, _, _) => _placeholder(),
    );
  }

  Widget _placeholder() => Container(
    width: width,
    height: height,
    color: AppColors.selectedOpt,
    alignment: Alignment.center,
    child: const AppIcon(AppIconKind.gift, size: 24, color: AppColors.muted),
  );
}
