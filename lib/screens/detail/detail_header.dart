import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/food_repository.dart';
import '../../l10n/strings.dart';
import '../../models/food_item.dart';
import '../../models/season_state.dart';
import '../../providers/home_controller.dart';
import '../../providers/library_controller.dart';
import '../../providers/settings_controller.dart';
import '../../theme/app_backdrop.dart';
import '../../theme/app_theme.dart';
import '../../theme/icon_service.dart';
import '../../theme/season_palette.dart';
import '../../widgets/food_actions.dart';
import '../../widgets/help_button.dart';
import '../../widgets/seasonality_three_dots.dart';
import '../family_screen.dart';

/// Tags, name, scientific name and the three actions, above the sections.
class DetailHeader extends StatelessWidget {
  const DetailHeader({super.key, required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final month = context.select<HomeController, int>((h) => h.month);
    final calendar = context.select<SettingsController, SeasonCalendar>((st) => st.resolver.resolve(item));
    final state = calendar.at(month);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Chip(visualDensity: VisualDensity.compact, label: Text(s.category(item.category))),
            Chip(
              visualDensity: VisualDensity.compact,
              avatar: SeasonDot(state: state, size: 18, showIcon: true),
              label: Text(
                '${state == SeasonState.unknown ? s.unknownTitle : s.state(state)}'
                '${calendar.isApproximate ? ' ≈' : ''}',
              ),
              backgroundColor: SeasonPalette.color(state, theme.brightness).withValues(alpha: 0.15),
            ),
            if (item.hasDopIgp)
              Chip(
                visualDensity: VisualDensity.compact,
                label: Text(s.dopOnlyChip),
                backgroundColor: AppTheme.highlightPill(theme.colorScheme),
                side: AppTheme.highlightPillSide(theme.colorScheme),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                item.name.of(s.lang),
                style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            SeasonalityThreeDots(calendar: calendar, month: month, scale: 1.3),
          ],
        ),
        if (item.scientificName != null) _ScientificName(item: item),
        const SizedBox(height: 14),
        _Actions(id: item.id),
      ],
    );
  }
}

/// "Solanum lycopersicum · Solanaceae": the family opens the list of the
/// products that belong to it.
class _ScientificName extends StatefulWidget {
  const _ScientificName({required this.item});
  final FoodItem item;

  @override
  State<_ScientificName> createState() => _ScientificNameState();
}

class _ScientificNameState extends State<_ScientificName> {
  late final _familyTap = TapGestureRecognizer()..onTap = _openFamily;

  void _openFamily() =>
      Navigator.of(context).push(AppPageRoute(builder: (_) => FamilyScreen(family: widget.item.family!)));

  @override
  void dispose() {
    _familyTap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final family = widget.item.family;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: widget.item.scientificName!,
            style: TextStyle(color: cs.onSurfaceVariant, fontStyle: FontStyle.italic),
          ),
          if (family != null) ...[
            TextSpan(
              text: ' · ',
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
            TextSpan(
              text: context.read<FoodDatabase>().familyName(family).of(context.lang),
              style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600),
              recognizer: _familyTap,
            ),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: GestureDetector(
                onTap: _openFamily,
                child: Icon(Icons.chevron_right_rounded, size: 18, color: cs.primary),
              ),
            ),
          ],
          const WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: HelpButton(field: 'botany.scientific_name', size: 16),
          ),
        ],
      ),
      style: theme.textTheme.bodyMedium,
    );
  }
}

/// Favourite · I Don't Eat It · In List.
class _Actions extends StatelessWidget {
  const _Actions({required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lib = context.read<LibraryController>();
    final (favorite, disliked, inList) = context.select<LibraryController, (bool, bool, bool)>(
      (l) => (l.isFavorite(id), l.isDisliked(id), l.isInShoppingList(id)),
    );
    return Row(
      spacing: 8,
      children: [
        _ActionButton(
          icon: favorite ? FoodActionStyle.favoriteActiveIcon : FoodActionStyle.favoriteIcon,
          activeColor: FoodActionStyle.favoriteColor,
          label: s.favorite,
          selected: favorite,
          onTap: () => lib.toggleFavorite(id),
        ),
        _ActionButton(
          icon: disliked ? FoodActionStyle.dislikeActiveIcon : FoodActionStyle.dislikeIcon,
          activeColor: _ActionButton.dangerColor,
          danger: true,
          label: s.dislike,
          selected: disliked,
          onTap: () => lib.toggleDisliked(id),
        ),
        _ActionButton(
          icon: inList ? FoodActionStyle.shoppingActiveIcon : FoodActionStyle.shoppingIcon,
          activeColor: FoodActionStyle.shoppingColor,
          label: s.inList,
          selected: inList,
          onTap: () => lib.toggleShopping(id),
        ),
      ].map((button) => Expanded(child: button)).toList(),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.activeColor,
    this.danger = false,
  });

  /// Red of the active "I Don't Eat It" button.
  static const dangerColor = Color(0xFFE53935);

  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Icon colour when selected.
  final Color activeColor;

  /// Exclusion action: when active it turns red instead of green
  /// (same glow as the other buttons, only the tint changes).
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tint = danger ? dangerColor : cs.primary;
    final selectedBg = danger
        ? Color.alphaBlend(dangerColor.withValues(alpha: 0.16), cs.surface)
        : cs.secondaryContainer;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: selected
            ? [BoxShadow(color: tint.withValues(alpha: danger ? 0.22 : 0.25), blurRadius: 14, spreadRadius: 0.5)]
            : null,
      ),
      child: Material(
        color: selected ? selectedBg : cs.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Column(
              children: [
                SlotIcon(icon, color: selected ? activeColor : cs.onSurfaceVariant),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
