import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/food_repository.dart';
import '../l10n/strings.dart';
import '../providers/library_controller.dart';
import '../theme/app_backdrop.dart';
import '../theme/icon_service.dart';
import '../widgets/expandable.dart';
import '../widgets/food_actions.dart';
import '../widgets/pill_nav_bar.dart';
import 'home_screen.dart' show ShoppingModeToggle;
import 'shopping/add_item_field.dart';
import 'shopping/shopping_cards.dart';
import 'storage_tips_screen.dart';

/// TAB 2 — Shopping List, designed for use at the counter/in the supermarket:
/// "in the cart" tick, what to check, weight to buy, and at the end the
/// storage tips.
class ShoppingListScreen extends StatelessWidget {
  const ShoppingListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final byId = context.read<FoodDatabase>().byId;
    final (ids, inCartIds, custom) = context
        .select<LibraryController, (List<String>, Set<String>, List<CustomShoppingItem>)>(
          (l) => (l.shoppingListIds, l.inCartIds, l.customItems),
        );
    final items = [for (final id in ids) ?byId[id]];

    // Still to buy first, already in the cart at the bottom. Free-text items
    // always below fruit and vegetables (the produce section is where every
    // shopping trip starts).
    final toBuy = [
      for (final i in items)
        if (!inCartIds.contains(i.id)) ShoppingCard(key: ValueKey('shop-${i.id}'), item: i),
    ];
    final customToBuy = [
      for (final c in custom)
        if (!c.done) CustomItemCard(key: ValueKey('custom-${c.id}'), item: c),
    ];
    final done = [
      for (final i in items)
        if (inCartIds.contains(i.id)) ShoppingCard(key: ValueKey('shop-${i.id}'), item: i),
      for (final c in custom)
        if (c.done) CustomItemCard(key: ValueKey('custom-${c.id}'), item: c),
    ];
    final isEmpty = items.isEmpty && custom.isEmpty;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.shoppingTitle),
        centerTitle: true,
        actions: [
          const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: ShoppingModeToggle()),
          if (!isEmpty) _ClearMenu(hasDone: done.isNotEmpty),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 0, 16, PillNavBar.overlap(context)),
        children: [
          Text(
            s.shoppingCounter(toBuy.length + customToBuy.length, done.length),
            textAlign: TextAlign.center,
            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          const AddItemField(),
          if (items.isNotEmpty) ...[const SizedBox(height: 12), const _StorageBanner()],
          const SizedBox(height: 12),
          if (isEmpty) const _EmptyList(),
          ...toBuy,
          if (customToBuy.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
              child: Row(
                children: [
                  Icon(Icons.edit_note_rounded, size: 20, color: theme.colorScheme.primary),
                  const SizedBox(width: 6),
                  Text(s.otherItemsHeader, style: theme.textTheme.titleSmall),
                ],
              ),
            ),
            ...customToBuy,
          ],
          if (done.isNotEmpty) _DoneSection(cards: done),
        ],
      ),
    );
  }
}

/// "⋮" menu: remove what is already picked up, or empty the list.
class _ClearMenu extends StatelessWidget {
  const _ClearMenu({required this.hasDone});
  final bool hasDone;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final library = context.read<LibraryController>();
    PopupMenuItem<VoidCallback> entry(String icon, String label, VoidCallback action, {bool enabled = true}) =>
        PopupMenuItem(
          value: action,
          enabled: enabled,
          child: ListTile(contentPadding: EdgeInsets.zero, leading: SlotIcon(icon), title: Text(label)),
        );
    return PopupMenuButton<VoidCallback>(
      tooltip: s.clearList,
      icon: const Icon(Icons.more_vert_rounded),
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        entry('shopping.clear_completed', s.clearCompleted, library.clearCompleted, enabled: hasDone),
        entry('shopping.clear_list', s.clearList, () async {
          if (await _confirm(context, s)) library.clearShopping();
        }),
      ],
    );
  }

  static Future<bool> _confirm(BuildContext context, S s) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          content: Text(s.clearListConfirm),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(s.cancel)),
            FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(s.clearList)),
          ],
        ),
      ) ??
      false;
}

class _EmptyList extends StatelessWidget {
  const _EmptyList();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Column(
        children: [
          Text(s.shoppingEmpty, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          // The icon in the text is the same as on the cards ("add to list").
          Text.rich(
            TextSpan(
              children: [
                for (final (i, part) in s.shoppingEmptyHint.split('{icon}').indexed) ...[
                  if (i > 0)
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: SlotIcon(FoodActionStyle.shoppingIcon, size: 18, color: theme.colorScheme.primary),
                    ),
                  TextSpan(text: part),
                ],
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// "Already got": folds and unfolds like the other sections of the app.
class _DoneSection extends StatelessWidget {
  const _DoneSection({required this.cards});
  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final collapsed = context.select<LibraryController, bool>((l) => l.doneCollapsed);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: context.read<LibraryController>().toggleDoneCollapsed,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
            child: Row(
              children: [
                SlotIcon('shopping.in_cart', size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 6),
                Expanded(child: Text(context.s.inCartHeader(cards.length), style: theme.textTheme.titleSmall)),
                ExpandArrow(open: !collapsed),
              ],
            ),
          ),
        ),
        Expandable(
          open: !collapsed,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: cards),
        ),
      ],
    );
  }
}

/// "Done shopping?" banner → storage guide.
class _StorageBanner extends StatelessWidget {
  const _StorageBanner();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.primaryContainer.withValues(alpha: 0.75),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(AppPageRoute(builder: (_) => const StorageTipsScreen())),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              SlotIcon('shopping.done_shopping', color: cs.onPrimaryContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.doneShoppingTitle,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(color: cs.onPrimaryContainer),
                    ),
                    Text(
                      s.doneShoppingSub,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onPrimaryContainer),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: cs.onPrimaryContainer),
            ],
          ),
        ),
      ),
    );
  }
}
