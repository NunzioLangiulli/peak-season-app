import 'package:material_ui/material_ui.dart';

/// Content that unfolds below its title with the same movement everywhere.
class Expandable extends StatelessWidget {
  const Expandable({super.key, required this.open, required this.child});

  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOutCubic,
    alignment: Alignment.topCenter,
    child: open ? child : const SizedBox(width: double.infinity),
  );
}

/// Arrow of a title that opens and closes: it turns up when open.
class ExpandArrow extends StatelessWidget {
  const ExpandArrow({super.key, required this.open, this.color});

  final bool open;
  final Color? color;

  @override
  Widget build(BuildContext context) => AnimatedRotation(
    turns: open ? 0.5 : 0,
    duration: const Duration(milliseconds: 200),
    child: Icon(Icons.expand_more_rounded, color: color),
  );
}
