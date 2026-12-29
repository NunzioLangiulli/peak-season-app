import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/food_item.dart';
import 'food_image.dart';

/// Full-screen gallery of the product page: pinch-to-zoom on every
/// photo and circular scrolling (after the last it goes back to the first, and vice versa).
class FullscreenGallery extends StatefulWidget {
  const FullscreenGallery({super.key, required this.item, this.initialIndex = 0});

  final FoodItem item;
  final int initialIndex;

  static Future<void> show(BuildContext context, FoodItem item, {int initialIndex = 0}) => Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => FullscreenGallery(item: item, initialIndex: initialIndex),
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
    ),
  );

  @override
  State<FullscreenGallery> createState() => _FullscreenGalleryState();
}

class _FullscreenGalleryState extends State<FullscreenGallery> {
  /// Starting page far from the ends: scrolling is "infinite".
  static const _loops = 1000;
  late final int _n = widget.item.gallery.length;
  late final PageController _page = PageController(initialPage: _n * (_loops ~/ 2) + widget.initialIndex);
  late int _index = widget.initialIndex;
  final _zoom = TransformationController();
  bool _zoomed = false;

  /// Fingers on the screen. With two or more the page cannot scroll, so
  /// the pinch always goes to the zoom (since Flutter 3.50 the PageView
  /// could win the gesture and the photo no longer zoomed).
  final _pointers = <int>{};
  bool get _pinching => _pointers.length > 1;

  void _pointerDown(PointerDownEvent e) {
    final before = _pinching;
    _pointers.add(e.pointer);
    if (_pinching != before) setState(() {});
  }

  void _pointerUp(PointerEvent e) {
    final before = _pinching;
    _pointers.remove(e.pointer);
    if (_pinching != before) setState(() {});
  }

  @override
  void dispose() {
    _page.dispose();
    _zoom.dispose();
    super.dispose();
  }

  void _resetZoom() {
    _zoom.value = Matrix4.identity();
    if (_zoomed) setState(() => _zoomed = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final gallery = widget.item.gallery;
    final credit = widget.item.imageCredits[gallery[_index]];
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Listener(
            onPointerDown: _pointerDown,
            onPointerUp: _pointerUp,
            onPointerCancel: _pointerUp,
            child: PageView.builder(
              controller: _page,
              // with the photo zoomed in, or two fingers pinching, the gesture
              // moves/zooms the photo, not the page
              physics: _zoomed || _pinching ? const NeverScrollableScrollPhysics() : const PageScrollPhysics(),
              itemCount: _n == 1 ? 1 : null,
              onPageChanged: (p) {
                _resetZoom();
                setState(() => _index = p % _n);
              },
              itemBuilder: (_, p) {
                final i = p % _n;
                return InteractiveViewer(
                  transformationController: i == _index ? _zoom : null,
                  minScale: 1,
                  maxScale: 5,
                  onInteractionEnd: (_) {
                    final z = _zoom.value.getMaxScaleOnAxis() > 1.02;
                    if (z != _zoomed) setState(() => _zoomed = z);
                  },
                  child: GestureDetector(
                    // double tap: back to the whole photo
                    onDoubleTap: _resetZoom,
                    child: Center(
                      child: FoodImage(item: widget.item, file: gallery[i], full: true, fit: BoxFit.contain),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: CircleAvatar(
                backgroundColor: Colors.white.withValues(alpha: 0.16),
                child: IconButton(
                  tooltip: s.close,
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_n > 1) GalleryDots(count: _n, index: _index, idleOpacity: 0.45),
                    if (credit != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '© ${credit.author} · ${credit.license}',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dots under a gallery: the current photo is a longer one.
class GalleryDots extends StatelessWidget {
  const GalleryDots({super.key, required this.count, required this.index, required this.idleOpacity});
  final int count;
  final int index;
  final double idleOpacity;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < count; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: i == index ? 18 : 7,
          height: 7,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: i == index ? 0.95 : idleOpacity),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
    ],
  );
}
