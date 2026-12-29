import 'package:material_ui/material_ui.dart';

import 'app_backdrop.dart';

/// Space to leave at the bottom of a scrolling page so the last card is
/// never cut by the rounded corners of the phone screen: the system inset
/// (gesture bar / buttons) plus a margin larger than typical corner radii.
double safeBottomPadding(BuildContext context, {double extra = 48}) =>
    MediaQuery.viewPaddingOf(context).bottom + extra;

/// Soft fade of the content at the bottom edge of the screen: whatever
/// scrolls under the rounded screen corners fades out instead of being
/// visibly clipped. Works on any screen shape.
///
/// It draws the end of the page background ([AppBackdrop]) over the content,
/// more and more opaque: the same look as fading the content itself, which
/// would need an off-screen layer as large as the screen on every frame.
class BottomEdgeFade extends StatelessWidget {
  const BottomEdgeFade({super.key, required this.child});
  final Widget child;

  static const _height = 36.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Stack(
      fit: StackFit.expand,
      children: [
        child,
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: _height,
          child: IgnorePointer(
            child: RepaintBoundary(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black],
                ).createShader,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.bottomCenter,
                    maxHeight: box.maxHeight,
                    minHeight: box.maxHeight,
                    child: const AppBackdrop(child: SizedBox.expand()),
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
