import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/food_repository.dart';
import '../l10n/strings.dart';
import '../models/app_enums.dart';
import '../models/season_state.dart';
import '../providers/home_controller.dart';
import '../providers/home_lists.dart';
import '../providers/notification_controller.dart';
import '../widgets/calendar_view.dart';
import '../widgets/filter_bar.dart';
import '../widgets/food_cards.dart';
import '../widgets/month_selector.dart';
import '../widgets/no_data_section.dart';
import '../widgets/pill_nav_bar.dart';
import '../widgets/season_legend_sheet.dart';
import '../widgets/seasonality_three_dots.dart';
import '../theme/icon_service.dart';
import '../widgets/app_snack_bar.dart';

/// TAB 1 — "Peak Season". Each part listens only to what it shows: a tap on
/// a heart rebuilds that heart, not the page.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          _Header(),
          MonthSelector(),
          _SeasonPulse(),
          FilterBar(),
          _ActiveFilterChips(),
          SizedBox(height: 8),
          Expanded(child: _ProductList()),
        ],
      ),
    ),
  );
}

/// The products of the month, in the chosen view.
class _ProductList extends StatelessWidget {
  const _ProductList();

  @override
  Widget build(BuildContext context) {
    final (:main, :noData) = context.watchHomeLists();
    final (viewMode, query) = context.select<HomeController, (HomeViewMode, String)>((h) => (h.viewMode, h.query));
    final bottom = PillNavBar.overlap(context);
    // With an active search the "No Data" section opens by itself, so
    // the searched product is always visible.
    final noDataSection = NoDataSection(
      key: ValueKey('nodata-${viewMode.name}'),
      entries: noData,
      viewMode: viewMode,
      initiallyExpanded: query.isNotEmpty || main.isEmpty,
    );
    // A new search starts from the top, so the best match is visible.
    final listKey = PageStorageKey('${viewMode.name}-$query');

    Widget scrollView(Widget products) => CustomScrollView(
      key: listKey,
      slivers: [
        SliverPadding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), sliver: products),
        SliverToBoxAdapter(child: noDataSection),
        SliverToBoxAdapter(child: SizedBox(height: bottom)),
      ],
    );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: KeyedSubtree(
        key: ValueKey(viewMode),
        child: main.isEmpty && noData.isEmpty
            ? _EmptyState(bottomPadding: bottom)
            : switch (viewMode) {
                HomeViewMode.grid => scrollView(
                  SliverGrid.builder(
                    gridDelegate: homeGridDelegate,
                    itemCount: main.length,
                    itemBuilder: (_, i) => FoodGridCard(key: ValueKey(main[i].item.id), entry: main[i]),
                  ),
                ),
                HomeViewMode.list => scrollView(
                  SliverList.separated(
                    itemCount: main.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => FoodListCard(key: ValueKey(main[i].item.id), entry: main[i]),
                  ),
                ),
                HomeViewMode.calendar => CalendarView(
                  listKey: listKey,
                  entries: main,
                  bottomPadding: bottom,
                  footer: noDataSection,
                ),
              },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final home = context.read<HomeController>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 12, 8),
      child: SizedBox(
        height: 44,
        child: Stack(
          alignment: Alignment.center,
          children: [
            GestureDetector(
              // Tapping the title goes back to the current month.
              onTap: () => home.setMonth(home.currentMonth),
              child: Text(
                s.appTitle,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "I'm out shopping" toggle: cart with bell + switch.
/// On = persistent notification with in-season products. It sits next to the heart
/// on Home and at the top of the Shopping List.
class ShoppingModeToggle extends StatelessWidget {
  const ShoppingModeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final notif = context.watch<NotificationController>();
    final active = notif.shoppingActive;
    final cs = Theme.of(context).colorScheme;

    Future<void> toggle(bool on) async {
      final messenger = ScaffoldMessenger.of(context);
      final ok = await notif.setShoppingMode(on);
      final msg = !ok
          ? s.notifPermissionDenied
          : (!notif.isSupported ? s.notifUnsupported : (on ? s.shoppingModeActivated : null));
      if (msg != null) showAppSnackBar(messenger, msg);
    }

    return Tooltip(
      message: active ? s.shoppingModeOn : s.shoppingModeOff,
      child: Semantics(
        toggled: active,
        label: s.shoppingModeOff,
        child: Material(
          color: active ? cs.primaryContainer : Colors.transparent,
          shape: StadiumBorder(side: BorderSide(color: active ? cs.primaryContainer : cs.outlineVariant)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => toggle(!active),
            child: Padding(
              padding: const EdgeInsets.only(left: 10, right: 2),
              child: SizedBox(
                height: 36,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SlotIcon(
                      'home.shopping_mode',
                      size: 22,
                      color: active ? cs.onPrimaryContainer : cs.onSurfaceVariant,
                    ),
                    Transform.scale(
                      scale: 0.72,
                      child: Switch(
                        value: active,
                        onChanged: toggle,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "12 at peak season · 40 in season" — month summary (the
/// month is already in the slider), opens the legend.
class _SeasonPulse extends StatelessWidget {
  const _SeasonPulse();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final cs = Theme.of(context).colorScheme;
    final entries = context.watchHomeLists().main;
    final month = context.select<HomeController, int>((h) => h.month);
    var peak = 0, inSeason = 0;
    for (final e in entries) {
      final st = e.calendar.at(month);
      if (st == SeasonState.peakSeason) peak++;
      if (st.isAvailable) inSeason++;
    }
    return InkWell(
      onTap: () => SeasonLegendSheet.show(context),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              s.pulse(peak, inSeason),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(width: 4),
            Icon(Icons.info_outline_rounded, size: 14, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

/// Removable chips for the active advanced filters, so the user always sees
/// why some products are missing.
class _ActiveFilterChips extends StatelessWidget {
  const _ActiveFilterChips();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final home = context.watch<HomeController>();
    final db = context.read<FoodDatabase>();
    final lang = context.lang;
    Widget chip(String label, VoidCallback onDeleted, {Widget? avatar}) =>
        InputChip(avatar: avatar, label: Text(label), onDeleted: onDeleted);
    String level(String code) => db.vocab('sustainability_level', code).of(lang);

    final chips = [
      // Fruit and Vegetables already show as lit in the bar: no tag. For the
      // sub-categories of "Other", the filtered one is shown.
      for (final c in home.otherCategoryTags) chip(s.category(c), () => home.toggleCategory(c)),
      for (final st in home.states) chip(s.state(st), () => home.toggleState(st)),
      for (final r in home.ripening)
        chip(db.vocab('ripening_and_storage.ripening_type', r).of(lang), () => home.toggleRipening(r)),
      for (final l in home.storage)
        chip(
          db.vocab('ripening_and_storage.primary_location', l).of(lang),
          () => home.toggleStorage(l),
          avatar: SlotIcon(storageSlot(l), size: 16),
        ),
      for (final l in home.carbon)
        chip(
          s.carbonTag(level(l)),
          () => home.toggleCarbon(l),
          avatar: const SlotIcon('detail.carbon_footprint', size: 16),
        ),
      for (final l in home.water)
        chip(
          s.waterTag(level(l)),
          () => home.toggleWater(l),
          avatar: const SlotIcon('detail.water_footprint', size: 16),
        ),
      if (home.dopOnly) chip(s.dopOnlyChip, () => home.setDopOnly(false)),
      if (home.includeNoData)
        chip(
          s.noDataChip,
          () => home.setIncludeNoData(false),
          avatar: const SeasonDot(state: SeasonState.unknown, size: 14),
        ),
      if (home.showHidden)
        chip(
          s.hiddenVisible,
          () => home.setShowHidden(false),
          avatar: const SlotIcon('home.hidden_visible', size: 16),
        ),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (_, i) => Theme(
          data: Theme.of(context).copyWith(visualDensity: VisualDensity.compact),
          child: chips[i],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.bottomPadding});
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(32, 24, 32, bottomPadding),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SlotIcon('home.no_results', size: 48, color: theme.colorScheme.outline),
            const SizedBox(height: 12),
            Text(s.noResults, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(s.noResultsHint, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: context.read<HomeController>().resetAll, child: Text(s.clearFilters)),
          ],
        ),
      ),
    );
  }
}
