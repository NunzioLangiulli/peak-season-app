import 'package:material_ui/material_ui.dart';

import '../data/food_repository.dart';
import '../models/app_enums.dart';
import '../models/food_item.dart';
import '../theme/icon_service.dart';

/// Product image from offline assets, with a placeholder for products
/// without a photo (and for any missing file).
class FoodImage extends StatelessWidget {
  const FoodImage({
    super.key,
    required this.item,
    this.file,
    this.full = false,
    this.fit = BoxFit.cover,
    this.boxSize,
  });

  final FoodItem item;

  /// Specific gallery file; default = main image.
  final String? file;

  /// true = 1080 px version (gallery), false = 600 px thumbnail.
  final bool full;
  final BoxFit fit;

  /// Side of the small square box the photo goes into, if any: the photo is
  /// then decoded at twice that size (sharp, but a fraction of the memory)
  /// instead of at full size.
  final double? boxSize;

  @override
  Widget build(BuildContext context) {
    final f = file ?? item.primaryImage;
    if (f == null) return FoodImagePlaceholder(category: item.category);
    return Image.asset(
      full ? AssetPaths.full(f) : AssetPaths.thumb(f),
      fit: fit,
      // no thumbnail is taller than wide, so the height is the side to match
      cacheHeight: boxSize == null ? null : (boxSize! * 2 * MediaQuery.devicePixelRatioOf(context)).round(),
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => FoodImagePlaceholder(category: item.category),
      frameBuilder: (context, child, frame, sync) {
        if (sync) return child;
        return AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: const Duration(milliseconds: 250),
          child: child,
        );
      },
    );
  }
}

/// Small square photo of a product with rounded corners (list rows).
class FoodThumb extends StatelessWidget {
  const FoodThumb({super.key, required this.item, required this.size, required this.radius});

  final FoodItem item;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: SizedBox.square(dimension: size, child: FoodImage(item: item, boxSize: size)),
  );
}

class FoodImagePlaceholder extends StatelessWidget {
  const FoodImagePlaceholder({super.key, required this.category});
  final FoodCategory category;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      color: cs.secondaryContainer.withValues(alpha: 0.6),
      alignment: Alignment.center,
      child: SlotIcon('category.${category.code}', size: 40, color: cs.onSecondaryContainer.withValues(alpha: 0.5)),
    );
  }
}
