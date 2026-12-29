import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/seasonality_resolver.dart';
import '../../l10n/strings.dart';
import '../../models/food_item.dart';
import '../../models/glossary.dart';
import '../../providers/home_controller.dart';
import '../../providers/library_controller.dart';
import '../../providers/settings_controller.dart';
import '../../theme/icon_service.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/food_actions.dart';
import '../../widgets/food_image.dart';
import '../../widgets/seasonality_three_dots.dart';
import 'yield_calculator.dart';

/// Card of a product on the list: tick, what to check, weight to buy.
class ShoppingCard extends StatelessWidget {
  const ShoppingCard({super.key, required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final library = context.read<LibraryController>();
    final done = context.select<LibraryController, bool>((l) => l.isInCart(item.id));
    final resolver = context.select<SettingsController, SeasonalityResolver>((st) => st.resolver);
    final month = context.select<HomeController, int>((h) => h.currentMonth);
    final edible = item.raw.number('nutrition_and_sustainability.edible_portion_percentage');
    void openDetail() => FoodNavigation.openDetail(context, item);

    return _SwipeCard(
      id: item.id,
      done: done,
      gap: 10,
      padding: const EdgeInsets.fromLTRB(6, 8, 12, 10),
      onToggle: () => library.toggleInCart(item.id),
      onRemove: () {
        final index = library.shoppingListIds.indexOf(item.id);
        library.removeFromShopping(item.id);
        return () => library.insertInShopping(index, item.id);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Tick(done: done, onToggle: () => library.toggleInCart(item.id)),
              GestureDetector(
                onTap: openDetail,
                child: FoodThumb(item: item, size: 52, radius: 12),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(onTap: openDetail, child: _Name(item.name.of(lang), done: done)),
              ),
              SeasonalityThreeDots(calendar: resolver.resolve(item), month: month),
            ],
          ),
          if (!done && !item.shoppingListPreview.isEmpty) _WhatToLookFor(item.shoppingListPreview.of(lang)),
          if (!done && edible != null)
            Padding(
              padding: const EdgeInsets.only(left: 6, top: 12),
              child: YieldCalculator(ediblePercent: edible.toDouble()),
            ),
        ],
      ),
    );
  }
}

/// Card of a free-text item: tick and text.
class CustomItemCard extends StatelessWidget {
  const CustomItemCard({super.key, required this.item});
  final CustomShoppingItem item;

  @override
  Widget build(BuildContext context) {
    final library = context.read<LibraryController>();
    void toggle() => library.toggleCustomDone(item.id);
    return _SwipeCard(
      id: item.id,
      done: item.done,
      gap: 6,
      padding: const EdgeInsets.fromLTRB(6, 0, 12, 0),
      onToggle: toggle,
      onRemove: () {
        final index = library.removeCustomItem(item.id);
        return () => library.insertCustomItem(index, item);
      },
      child: Row(
        children: [
          _Tick(done: item.done, onToggle: toggle, compact: true),
          const SizedBox(width: 6),
          Expanded(child: _Name(item.text, done: item.done)),
        ],
      ),
    );
  }
}

/// Frame of every card of the list: swipe right = picked up (or back to
/// buy), swipe left = delete, with "Undo"; dimmed once picked up.
class _SwipeCard extends StatelessWidget {
  const _SwipeCard({
    required this.id,
    required this.done,
    required this.gap,
    required this.padding,
    required this.onToggle,
    required this.onRemove,
    required this.child,
  });

  final String id;
  final bool done;

  /// Space below the card.
  final double gap;
  final EdgeInsets padding;
  final VoidCallback onToggle;

  /// Removes the item and returns what puts it back.
  final VoidCallback Function() onRemove;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: Dismissible(
        key: ValueKey('dismiss-$id'),
        background: _SwipeBackground(
          alignment: Alignment.centerLeft,
          icon: done ? Icons.remove_done_rounded : Icons.check_rounded,
          background: cs.primaryContainer,
          foreground: cs.onPrimaryContainer,
        ),
        secondaryBackground: _SwipeBackground(
          alignment: Alignment.centerRight,
          icon: Icons.delete_outline_rounded,
          background: cs.errorContainer,
          foreground: cs.onErrorContainer,
        ),
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.endToStart) return true;
          HapticFeedback.selectionClick();
          onToggle();
          return false; // the card stays, it only moves section
        },
        onDismissed: (_) {
          final messenger = ScaffoldMessenger.of(context);
          final undo = onRemove();
          showAppSnackBar(messenger, s.removedFromList, action: SnackBarAction(label: s.undo, onPressed: undo));
        },
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: done ? 0.6 : 1,
          child: Card(child: Padding(padding: padding, child: child)),
        ),
      ),
    );
  }
}

/// What appears under a card while it is swiped.
class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.alignment,
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final Alignment alignment;
  final IconData icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    alignment: alignment,
    padding: const EdgeInsets.symmetric(horizontal: 24),
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
    child: Icon(icon, color: foreground),
  );
}

class _Tick extends StatelessWidget {
  const _Tick({required this.done, required this.onToggle, this.compact = false});

  final bool done;
  final VoidCallback onToggle;
  final bool compact;

  @override
  Widget build(BuildContext context) => Checkbox(
    visualDensity: compact ? VisualDensity.compact : null,
    value: done,
    shape: const CircleBorder(),
    onChanged: (_) {
      HapticFeedback.selectionClick();
      onToggle();
    },
  );
}

/// Name of an item, struck through once picked up.
class _Name extends StatelessWidget {
  const _Name(this.text, {required this.done});

  final String text;
  final bool done;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.titleMedium?.copyWith(decoration: done ? TextDecoration.lineThrough : null),
  );
}

class _WhatToLookFor extends StatelessWidget {
  const _WhatToLookFor(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(6, 8, 0, 0),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: cs.secondaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SlotIcon('shopping.how_to_choose', size: 17, color: cs.onSecondaryContainer),
              const SizedBox(width: 6),
              Text(
                context.s.whatToLookFor,
                style: theme.textTheme.labelLarge?.copyWith(color: cs.onSecondaryContainer),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSecondaryContainer, height: 1.35)),
        ],
      ),
    );
  }
}
