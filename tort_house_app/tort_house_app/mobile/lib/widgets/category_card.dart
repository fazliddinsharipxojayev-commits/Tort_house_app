import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/colors.dart';
import '../core/theme/typography.dart';
import '../data/models/bakery_models.dart';
import 'app_image.dart';
import 'pressable_scale.dart';

class CategoryCard extends StatelessWidget {
  const CategoryCard({
    required this.category,
    required this.productCount,
    super.key,
    this.index = 0,
  });

  final Category category;
  final int productCount;

  /// Yonma-yon kartalar foni bir xil bo‘lib qolmasligi uchun.
  final int index;

  static const _tints = [
    AppColors.blush,
    AppColors.sand,
    AppColors.warnBg,
    AppColors.selectedOpt,
  ];

  @override
  Widget build(BuildContext context) => Material(
    color: _tints[index % _tints.length],
    clipBehavior: Clip.antiAlias,
    borderRadius: BorderRadius.circular(20),
    child: PressableScale(
      child: InkWell(
        onTap: () => context.push('/categories/${category.id}'),
        child: Stack(
          children: [
            Positioned(
              right: -18,
              bottom: -18,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: AppColors.card,
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: AppImage(category.imageKey, width: 98, height: 98),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.h2.copyWith(fontSize: 17, height: 1.1),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$productCount mahsulot',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.burgundy,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
