import 'package:material_ui/material_ui.dart';

import '../theme/icon_service.dart';

/// Large icon in a tinted circle, at the top of the first-launch pages.
class IconMedallion extends StatelessWidget {
  const IconMedallion(this.slot, {super.key});

  /// Icon slot (IconService).
  final String slot;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(shape: BoxShape.circle, color: primary.withValues(alpha: 0.14)),
      alignment: Alignment.center,
      child: SlotIcon(slot, size: 52, color: primary),
    );
  }
}
