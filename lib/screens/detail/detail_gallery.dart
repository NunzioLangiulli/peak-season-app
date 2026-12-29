import 'package:material_ui/material_ui.dart';

import '../../models/food_item.dart';
import '../../widgets/food_image.dart';
import '../../widgets/fullscreen_gallery.dart';

/// Photos at the top of the product page: swipeable, with dots and credits.
class DetailGallery extends StatefulWidget {
  const DetailGallery({super.key, required this.item});
  final FoodItem item;

  @override
  State<DetailGallery> createState() => _DetailGalleryState();
}

class _DetailGalleryState extends State<DetailGallery> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final gallery = item.gallery;
    final heroTag = 'food-${item.id}';
    if (gallery.isEmpty) {
      return Hero(
        tag: heroTag,
        child: FoodImagePlaceholder(category: item.category),
      );
    }
    final credit = item.imageCredits[gallery[_index]];
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: gallery.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (_, i) {
            final photo = GestureDetector(
              onTap: () => FullscreenGallery.show(context, item, initialIndex: i),
              child: FoodImage(item: item, file: gallery[i], full: true),
            );
            return i == 0 ? Hero(tag: heroTag, child: photo) : photo;
          },
        ),
        if (gallery.length > 1)
          Positioned(
            bottom: 14,
            left: 0,
            right: 0,
            child: GalleryDots(count: gallery.length, index: _index, idleOpacity: 0.55),
          ),
        if (credit != null)
          Positioned(
            right: 8,
            bottom: 30,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 240),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '© ${credit.author} · ${credit.license}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 10),
              ),
            ),
          ),
      ],
    );
  }
}
