import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/food_repository.dart';
import '../l10n/strings.dart';
import '../models/app_enums.dart';
import '../models/food_item.dart';
import '../models/glossary.dart';
import '../models/nutrition_claims.dart';
import '../models/season_state.dart';
import '../providers/detail_layout_controller.dart';
import '../providers/home_controller.dart';
import '../providers/library_controller.dart';
import '../providers/settings_controller.dart';
import '../theme/season_palette.dart';
import '../widgets/calendar_view.dart';
import '../widgets/food_actions.dart';
import '../widgets/food_image.dart';
import '../widgets/help_button.dart';
import '../widgets/detail_parts.dart';
import '../widgets/section_links.dart';
import '../widgets/fullscreen_gallery.dart';
import '../widgets/seasonality_three_dots.dart';
import '../widgets/source_link_tile.dart';
import '../widgets/storage_summary.dart';
import '../widgets/tag_pill.dart';
import 'family_screen.dart';
import '../theme/app_backdrop.dart';
import '../theme/app_theme.dart';
import '../theme/icon_service.dart';
import '../theme/screen_edges.dart';

/// Product page, in wireframe order: gallery, category, name and
/// actions, state, scientific name, calendar, then the database sections.
/// Recipes come in Phase 3.
class FoodDetailScreen extends StatefulWidget {
  const FoodDetailScreen({super.key, required this.itemId});
  final String itemId;

  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends State<FoodDetailScreen> {
  final _page = PageController();
  int _index = 0;
  // iOS back button: shown while the photo is on screen, hidden once scrolled past it.
  bool _backVisible = true;

  /// Section that a "?" link asked to open (see [SectionLinks]).
  final _openRequest = ValueNotifier<DetailSection?>(null);

  /// Places a "?" link can scroll to, by database field.
  final _anchors = {for (final f in _linkTargets.keys) f: GlobalKey()};

  /// Fields a glossary `section_links` can point to, with their section.
  static const _linkTargets = {'nutrition_and_sustainability.culinary_waste_reduction': DetailSection.curiosities};

  @override
  void dispose() {
    _page.dispose();
    _openRequest.dispose();
    super.dispose();
  }

  bool _canOpen(String field, FoodItem item, AppLanguage lang, DetailLayoutController layout) {
    final section = _linkTargets[field];
    return section != null && layout.visibleOrder.contains(section) && item.raw.text(field).of(lang).isNotEmpty;
  }

  void _open(String field) {
    _openRequest.value = _linkTargets[field];
    // after the sheet has closed and the section has opened
    Future.delayed(const Duration(milliseconds: 320), () {
      _openRequest.value = null;
      final target = _anchors[field]?.currentContext;
      if (target != null && target.mounted) {
        Scrollable.ensureVisible(
          target,
          alignment: 0.15,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final db = context.read<FoodDatabase>();
    final item = db.byId[widget.itemId]!;
    final settings = context.watch<SettingsController>();
    final lang = settings.language;
    final month = context.select<HomeController, int>((h) => h.month);
    final calendar = settings.resolver.resolve(item);
    final lib = context.watch<LibraryController>();
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final gallery = item.gallery;
    final credit = gallery.isEmpty ? null : item.imageCredits[gallery[_index]];
    final state = calendar.at(month);
    final layout = context.watch<DetailLayoutController>();

    // Back navigation: Android uses the system gesture / buttons, so no
    // on-screen button. iOS keeps a small round button over the photo that
    // fades out once the photo scrolls away (the edge swipe always works). The pinned bar is only as tall as the status bar,
    // so the system icons stay readable without a full-width toolbar.
    final showBack = theme.platform == TargetPlatform.iOS;
    final scroll = BottomEdgeFade(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              stretch: true,
              expandedHeight: 300,
              toolbarHeight: 0,
              automaticallyImplyLeading: false,
              backgroundColor: (theme.brightness == Brightness.dark ? Colors.black : const Color(0xFFF3F5EE))
                  .withValues(alpha: 0.86),
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (gallery.isEmpty)
                      Hero(
                        tag: 'food-${item.id}',
                        child: FoodImagePlaceholder(category: item.category),
                      )
                    else
                      PageView.builder(
                        controller: _page,
                        itemCount: gallery.length,
                        onPageChanged: (i) => setState(() => _index = i),
                        itemBuilder: (_, i) {
                          final img = GestureDetector(
                            onTap: () => FullscreenGallery.show(context, item, initialIndex: i),
                            child: FoodImage(item: item, file: gallery[i], full: true),
                          );
                          return i == 0 ? Hero(tag: 'food-${item.id}', child: img) : img;
                        },
                      ),
                    if (gallery.length > 1)
                      Positioned(
                        bottom: 14,
                        left: 0,
                        right: 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < gallery.length; i++)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                width: i == _index ? 18 : 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: i == _index ? 0.95 : 0.55),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                          ],
                        ),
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
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, safeBottomPadding(context)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- Intestazione --------------------------------------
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
                            item.name.of(lang),
                            style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        SeasonalityThreeDots(calendar: calendar, month: month, scale: 1.3),
                      ],
                    ),
                    if (item.scientificName != null)
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: item.scientificName!,
                              style: TextStyle(color: cs.onSurfaceVariant, fontStyle: FontStyle.italic),
                            ),
                            if (item.family != null) ...[
                              TextSpan(
                                text: ' · ',
                                style: TextStyle(color: cs.onSurfaceVariant),
                              ),
                              // The family opens the list of products of the same family
                              TextSpan(
                                text: db.familyName(item.family!).of(lang),
                                style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () =>
                                      Navigator.of(context)
                                          .push(AppPageRoute(builder: (_) => FamilyScreen(family: item.family!))),
                              ),
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: GestureDetector(
                                  onTap: () =>
                                      Navigator.of(context)
                                          .push(AppPageRoute(builder: (_) => FamilyScreen(family: item.family!))),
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
                      ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _ActionButton(
                            icon: lib.isFavorite(item.id)
                                ? FoodActionStyle.favoriteActiveIcon
                                : FoodActionStyle.favoriteIcon,
                            color: lib.isFavorite(item.id) ? FoodActionStyle.favoriteColor : null,
                            label: s.favorite,
                            selected: lib.isFavorite(item.id),
                            onTap: () => lib.toggleFavorite(item.id),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ActionButton(
                            icon: lib.isDisliked(item.id)
                                ? FoodActionStyle.dislikeActiveIcon
                                : FoodActionStyle.dislikeIcon,
                            color: lib.isDisliked(item.id) ? _ActionButton.dangerColor : null,
                            danger: true,
                            label: s.dislike,
                            selected: lib.isDisliked(item.id),
                            onTap: () => lib.toggleDisliked(item.id),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ActionButton(
                            icon: lib.isInShoppingList(item.id)
                                ? FoodActionStyle.shoppingActiveIcon
                                : FoodActionStyle.shoppingIcon,
                            color: lib.isInShoppingList(item.id) ? FoodActionStyle.shoppingColor : null,
                            label: s.inList,
                            selected: lib.isInShoppingList(item.id),
                            onTap: () => lib.toggleShopping(item.id),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Blocks in the order and mode chosen in Settings.
                    for (final id in layout.visibleOrder)
                      switch (id) {
                        DetailSection.calendar => _Section(
                          id: DetailSection.calendar,
                          title: s.seasonCalendar,
                          helpLegend: true,
                          helpField:
                              settings.zone == ClimaticZone.mediterranean &&
                                  settings.area != ItalyMacroArea.euficMediterranean
                              ? 'seasonality.italy_macro_areas'
                              : 'seasonality.eufic_climatic_zones',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _AreaLabel(
                                text: settings.zone == ClimaticZone.mediterranean
                                    ? s.area(settings.area)
                                    : s.zone(settings.zone),
                                area: settings.zone == ClimaticZone.mediterranean ? settings.area : null,
                                zone: settings.zone,
                              ),
                              const SizedBox(height: 8),
                              _HighlightedCalendar(calendar: calendar, month: month, height: 22),
                              // Long-keeping products: why the season
                              // lasts longer than the harvest (seasonality.availability_note).
                              if (item.raw.text('seasonality.availability_note').of(lang).isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SlotIcon('detail.availability_note', size: 18, color: cs.primary),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        item.raw.text('seasonality.availability_note').of(lang),
                                        style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              if (calendar.isApproximate) ...[
                                const SizedBox(height: 10),
                                TextWithHelp(
                                  '≈ ${db.vocab('seasonality.estimates', 'estimate').of(lang)}: '
                                  '${db.vocab('seasonality.estimates.from', calendar.sourceKey).of(lang)}',
                                  helpIds: const ['seasonality_estimate'],
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                              if (!calendar.hasData) ...[
                                const SizedBox(height: 10),
                                _UnknownNotice(),
                                ?_referenceCalendar(
                                  context,
                                  settings.resolver.reference(item, order: db.referenceOrder),
                                  month,
                                ),
                              ],
                            ],
                          ),
                        ),
                        DetailSection.varieties => _VarietiesSection(item: item),
                        DetailSection.productionItaly => _ProductionItalySection(item: item),
                        DetailSection.buyStore => _BuyStoreSection(item: item),
                        DetailSection.nutrition => _NutritionSection(item: item),
                        DetailSection.allergens => _AllergensSection(item: item),
                        DetailSection.sustainability => _SustainabilitySection(item: item),
                        DetailSection.garden => _GardenSection(item: item),
                        DetailSection.curiosities => _CuriositiesSection(item: item),
                        DetailSection.recipes => _Section(
                          id: DetailSection.recipes,
                          title: s.secRecipes,
                          child: Text(s.recipesSoon, style: theme.textTheme.bodyMedium),
                        ),
                        DetailSection.links => _LinksSection(item: item),
                      },
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    final page = Scaffold(
      body: Stack(
        children: [
          if (showBack)
            NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
                  final visible = n.metrics.pixels < 300 - MediaQuery.paddingOf(context).top - 56;
                  if (visible != _backVisible) setState(() => _backVisible = visible);
                }
                return false;
              },
              child: scroll,
            )
          else
            scroll,
          if (showBack)
            Positioned(
              top: MediaQuery.paddingOf(context).top + 6,
              left: 6,
              child: IgnorePointer(
                ignoring: !_backVisible,
                child: AnimatedOpacity(
                  opacity: _backVisible ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: SizedBox.square(
                    dimension: 44,
                    child: CircleAvatar(
                      backgroundColor: Colors.black.withValues(alpha: 0.35),
                      child: const BackButton(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return _DetailScope(
      openRequest: _openRequest,
      anchors: _anchors,
      child: SectionLinks(canOpen: (f) => _canOpen(f, item, lang, layout), open: _open, child: page),
    );
  }
}

/// What a "?" link needs inside the page: the section to open and the
/// places to scroll to.
class _DetailScope extends InheritedWidget {
  const _DetailScope({required this.openRequest, required this.anchors, required super.child});

  final ValueNotifier<DetailSection?> openRequest;
  final Map<String, GlobalKey> anchors;

  static _DetailScope? of(BuildContext context) => context.getInheritedWidgetOfExactType<_DetailScope>();

  @override
  bool updateShouldNotify(_DetailScope oldWidget) => false;
}

/// Calendar of another zone with real data, when the chosen zone has none.
Widget? _referenceCalendar(BuildContext context, SeasonCalendar? ref, int month) {
  if (ref == null) return null;
  final s = context.s;
  final db = context.read<FoodDatabase>();
  final lang = context.read<SettingsController>().language;
  final theme = Theme.of(context);
  final zone = ref.sourceKey == 'italy_national'
      ? s.italyNational
      : db.vocab('seasonality.eufic_climatic_zones', ref.sourceKey).of(lang);
  return Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.referenceCalendar(zone), style: theme.textTheme.titleSmall),
        Text(s.referenceNote, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 8),
        Opacity(
          opacity: 0.85,
          child: _HighlightedCalendar(calendar: ref, month: month, height: 18),
        ),
      ],
    ),
  );
}

// =============================================================================
// Componenti comuni
// =============================================================================

/// Collapsible section box: title (tap to open/close), optional "?"
/// and content. The initial state comes from Settings.
class _Section extends StatefulWidget {
  const _Section({
    required this.id,
    required this.title,
    required this.child,
    this.helpField,
    this.helpIds = const [],
    this.helpLegend = false,
  });

  /// The "?" also shows the colour legend (calendar only).
  final bool helpLegend;

  final DetailSection id;
  final String title;
  final Widget child;
  final String? helpField;
  final List<String> helpIds;

  @override
  State<_Section> createState() => _SectionState();
}

class _SectionState extends State<_Section> {
  late bool _open = context.read<DetailLayoutController>().modeOf(widget.id) == SectionMode.open;
  ValueNotifier<DetailSection?>? _request;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _request?.removeListener(_onRequest);
    _request = _DetailScope.of(context)?.openRequest?..addListener(_onRequest);
  }

  @override
  void dispose() {
    _request?.removeListener(_onRequest);
    super.dispose();
  }

  /// A "?" link points inside this section: open it if collapsed.
  void _onRequest() {
    if (_request?.value == widget.id && !_open) setState(() => _open = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                child: Row(
                  children: [
                    SlotIcon(_sectionSlot(widget.id), size: 22, color: theme.colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(child: Text(widget.title, style: theme.textTheme.titleMedium)),
                    if (widget.helpField != null || widget.helpIds.isNotEmpty || widget.helpLegend)
                      HelpButton(field: widget.helpField, ids: widget.helpIds, size: 20, showLegend: widget.helpLegend),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(Icons.expand_more_rounded, color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _open
                  ? Padding(padding: const EdgeInsets.fromLTRB(16, 0, 12, 16), child: widget.child)
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

/// Icon slot in the title of a product page section.
String _sectionSlot(DetailSection d) => switch (d) {
  DetailSection.calendar => 'detail.section.calendar',
  DetailSection.varieties => 'detail.section.varieties',
  DetailSection.productionItaly => 'detail.section.production_italy',
  DetailSection.buyStore => 'detail.section.buy_store',
  DetailSection.nutrition => 'detail.section.nutrition',
  DetailSection.allergens => 'detail.section.allergens',
  DetailSection.sustainability => 'detail.section.sustainability',
  DetailSection.garden => 'detail.section.garden',
  DetailSection.curiosities => 'detail.section.curiosities',
  DetailSection.recipes => 'detail.section.recipes',
  DetailSection.links => 'detail.section.links',
};

/// Subtitle inside a section, with optional "?".

/// "Northern Italy" with the outline of Italy and the macro-area filled
/// (assets/icons/italy, from scripts/build_italy_area_icons.py).
class _AreaLabel extends StatelessWidget {
  const _AreaLabel({required this.text, this.area, this.zone});
  final String text;
  final ItalyMacroArea? area;

  /// EUFIC zone: mini map of Europe with the zone filled
  /// (assets/icons/zones_map, from scripts/build_europe_map.py), used when
  /// there is no Italian macro-area.
  final ClimaticZone? zone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final file = switch (area) {
      ItalyMacroArea.nord => 'nord',
      ItalyMacroArea.centro => 'centro',
      ItalyMacroArea.sudIsole => 'sud_isole',
      _ => null,
    };
    final ref = file != null ? 'svg:italy/$file' : (zone != null ? 'svg:zones_map/${zone!.code}' : null);
    return Row(
      children: [
        if (ref != null) ...[RefIcon(ref, size: 24, color: theme.colorScheme.primary), const SizedBox(width: 6)],
        Text(text, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ],
    );
  }
}

/// Month initials and dots from January to December, with the vertical
/// pill behind the selected month's column (as in the 12-month view).
class _HighlightedCalendar extends StatelessWidget {
  const _HighlightedCalendar({required this.calendar, required this.month, this.height = 22});
  final SeasonCalendar calendar;
  final int month;
  final double height;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final col = box.maxWidth / 12;
      return Stack(
        children: [
          Positioned(left: col * month + 1, width: col - 2, top: 0, bottom: 0, child: const MonthHighlightPill()),
          Column(
            children: [
              const SizedBox(height: 3),
              _MonthInitials(selected: month),
              const SizedBox(height: 4),
              MonthSquares(calendar: calendar, selected: month, height: height, allIcons: true),
              const SizedBox(height: 2),
            ],
          ),
        ],
      );
    },
  );
}

class _MonthInitials extends StatelessWidget {
  const _MonthInitials({this.selected});
  final int? selected;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    return Row(
      children: [
        for (var m = 0; m < 12; m++)
          Expanded(
            child: Center(
              child: Text(
                s.monthInitial(m),
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: m == selected ? FontWeight.w900 : FontWeight.w500,
                  color: m == selected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _UnknownNotice extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SeasonDot(state: SeasonState.unknown, size: 24, showIcon: true),
          const SizedBox(width: 10),
          Expanded(child: Text(s.unknownDescription, style: theme.textTheme.bodySmall?.copyWith(height: 1.4))),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
    this.danger = false,
  });

  /// Red of the active "I Don't Eat It" button.
  static const dangerColor = Color(0xFFE53935);

  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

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
                SlotIcon(icon, color: color ?? cs.onSurfaceVariant),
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

// =============================================================================
// Sezioni
// =============================================================================

class _VarietiesSection extends StatelessWidget {
  const _VarietiesSection({required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final r = item.raw;
    final theme = Theme.of(context);
    final dop = r.list('italian_varieties_and_territories.dop_igp_labels').map((e) => '$e').toList();
    final varieties = r
        .list('italian_varieties_and_territories.notable_varieties')
        .map((e) => '$e')
        .where((v) => !dop.contains(v))
        .toList();
    final patCount = r.number('nutrition_and_sustainability.traditional_products_pat.count')?.toInt() ?? 0;
    final patRegions = r.list('nutrition_and_sustainability.traditional_products_pat.regions').length;
    if (dop.isEmpty && varieties.isEmpty && patCount == 0) return const SizedBox.shrink();

    return _Section(
      id: DetailSection.varieties,
      title: s.secVarieties,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (dop.isNotEmpty) ...[
            SubHeading(s.dopIgp, icon: 'detail.dop_igp', field: 'italian_varieties_and_territories.dop_igp_labels'),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final d in dop)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: const SlotIcon('detail.dop_igp', size: 20),
                    backgroundColor: AppTheme.highlightPill(theme.colorScheme),
                    side: AppTheme.highlightPillSide(theme.colorScheme),
                    label: Text(d, style: theme.textTheme.labelMedium),
                  ),
              ],
            ),
          ],
          if (varieties.isNotEmpty) ...[
            SubHeading(
              s.notableVarieties,
              icon: 'detail.notable_varieties',
              field: 'italian_varieties_and_territories.notable_varieties',
            ),
            Para(varieties.join(' · ')),
          ],
          if (patCount > 0) ...[
            SubHeading('PAT', icon: 'detail.pat', field: 'nutrition_and_sustainability.traditional_products_pat'),
            Para(s.patCount(patCount, patRegions)),
          ],
        ],
      ),
    );
  }
}

/// Number with the language's separators: "44,1" / "44.1", "1.214.956" / "1,214,956".
String _formatNumber(num v, AppLanguage lang, {int decimals = 0}) {
  final fixed = v.toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final thousands = lang == AppLanguage.it ? '.' : ',';
  final intPart = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => thousands);
  if (parts.length == 1) return intPart;
  return '$intPart${lang == AppLanguage.it ? ',' : '.'}${parts[1]}';
}

/// "Where It Is Grown in Italy": ISTAT production shares by macro-area and
/// top regions (`production_italy`); hidden when the database has no figure.
class _ProductionItalySection extends StatelessWidget {
  const _ProductionItalySection({required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.watch<SettingsController>().language;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final p = item.raw.obj('production_italy');
    if (p.isEmpty) return const SizedBox.shrink();
    final shares = (p['macro_area_share_pct'] as Map?) ?? const {};
    final top = [...((p['top_regions'] as List?) ?? const []).whereType<Map>()];
    final total = p['total_tonnes'] as num?;
    final year = (p['year'] as num?)?.toInt();
    final note = LocalizedText.fromJson(p['note']).of(lang);
    final names = context.read<FoodDatabase>().regionNames;
    final caption = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);

    Widget areaRow(ItalyMacroArea a) {
      final v = shares[a.dbKey] as num?;
      if (v == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          children: [
            RefIcon('svg:italy/${a.dbKey}', size: 24, color: cs.primary),
            const SizedBox(width: 6),
            SizedBox(width: 130, child: Text(s.area(a), style: theme.textTheme.labelMedium)),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (v / 100).clamp(0, 1).toDouble(),
                  minHeight: 10,
                  color: cs.primary,
                  backgroundColor: cs.surfaceContainerHighest,
                ),
              ),
            ),
            SizedBox(
              width: 52,
              child: Text(
                '${_formatNumber(v, lang, decimals: 1)}%',
                textAlign: TextAlign.end,
                style: theme.textTheme.labelLarge,
              ),
            ),
          ],
        ),
      );
    }

    return _Section(
      id: DetailSection.productionItaly,
      title: s.secProductionItaly,
      helpField: 'production_italy',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (shares.isNotEmpty) ...[
            Text(s.productionByArea, style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
            for (final a in [ItalyMacroArea.nord, ItalyMacroArea.centro, ItalyMacroArea.sudIsole]) areaRow(a),
          ],
          if (top.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(s.productionTopRegions, style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: 2),
            for (final (i, r) in top.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  '${i + 1}. ${names['${r['region']}']?.of(lang) ?? '${r['region']}'} · '
                  '${_formatNumber((r['share_pct'] as num?) ?? 0, lang, decimals: 1)}%',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
          ],
          if (total != null && year != null) ...[
            const SizedBox(height: 10),
            Text(s.productionTotal(_formatNumber(total, lang), year), style: theme.textTheme.bodyMedium),
          ],
          // Only when one ISTAT figure covers several products (combined_with).
          if (note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(capitalizeFirst(note), style: caption),
          ],
        ],
      ),
    );
  }
}

class _BuyStoreSection extends StatelessWidget {
  const _BuyStoreSection({required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.watch<SettingsController>().language;
    return _Section(
      id: DetailSection.buyStore,
      title: s.secBuyStore,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SubHeading(s.whatToLookFor, icon: 'detail.how_to_choose'),
          Para(item.raw.text('buying_guide.detailed_selection').of(lang)),
          const Divider(height: 28),
          RipeningStorageBlock(item: item),
        ],
      ),
    );
  }
}

class _NutritionSection extends StatelessWidget {
  const _NutritionSection({required this.item});
  final FoodItem item;

  static String _n(num? v) {
    if (v == null) return '–';
    if (v >= 10) return v.toStringAsFixed(0);
    return v.toStringAsFixed(1).replaceAll('.0', '');
  }

  /// Light green of the Sustainability "low footprint" boxes.
  static const _favorable = Color(0xFF2E7D32);
  static const _warning = Color(0xFFC62828);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.watch<SettingsController>().language;
    final db = context.read<FoodDatabase>();
    final r = item.raw;
    const base = 'nutrition_and_sustainability';
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final kcal = r.number('$base.kcal_per_100g');
    if (kcal == null) return const SizedBox.shrink();

    // EU claims: product texts (IT and EN aligned) + rules from the
    // database (group, nutrient, tone).
    final claimsIt = r.list('$base.nutrition_claims_eu.it').map((e) => '$e').toList();
    final claimsLang = r.list('$base.nutrition_claims_eu.${lang.name}').map((e) => '$e').toList();
    final claims = [
      for (var i = 0; i < claimsIt.length; i++)
        (text: i < claimsLang.length ? claimsLang[i] : claimsIt[i], rule: db.claimRules.claims[claimsIt[i]]),
    ];
    // nutrient -> "strongest" tone (a warning beats a favourable note)
    final toneOf = <String, String>{};
    for (final c in claims) {
      final rule = c.rule;
      if (rule == null) continue;
      if (toneOf[rule.nutrient] != 'warning') toneOf[rule.nutrient] = rule.tone;
    }

    final micros =
        [...r.list('$base.vitamins'), ...r.list('$base.minerals')]
            .whereType<Map>()
            .where((m) => (m['percent_nrv'] as num? ?? 0) >= 7.5 || toneOf.containsKey(m['key']))
            .toList()
          ..sort((a, b) => (b['percent_nrv'] as num).compareTo(a['percent_nrv'] as num));

    // Box of a per-100 g value: grey, green if an EU claim flags it
    // positively, red if it flags it as something to watch.
    // dark theme: the green/red numbers a little lighter, to read on dark
    Color? numberColor(Color? c) =>
        c != null && theme.brightness == Brightness.dark ? Color.lerp(c, Colors.white, 0.35) : c;

    Widget macro(String label, num? v, String unit, List<String> nutrients) {
      final tone = nutrients
          .map((n) => toneOf[n])
          .whereType<String>()
          .fold<String?>(null, (a, t) => a == 'warning' || t == 'warning' ? 'warning' : t);
      final color = switch (tone) {
        'favorable' => _favorable,
        'warning' => _warning,
        _ => null,
      };
      return Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
          decoration: BoxDecoration(
            color: color?.withValues(alpha: 0.13) ?? cs.onSurface.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('${_n(v)}$unit', style: theme.textTheme.titleMedium?.copyWith(color: numberColor(color))),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(color: color ?? cs.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget claimChip(String text, ClaimRule? rule) => Chip(
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      side: (rule?.isWarning ?? false)
          ? BorderSide(color: _warning.withValues(alpha: 0.5))
          : AppTheme.highlightPillSide(cs) ?? BorderSide(color: cs.outlineVariant),
      backgroundColor: AppTheme.highlightPill(cs),
      label: Text(text, style: theme.textTheme.labelSmall),
    );

    // Group by prefix only if the group has at least 2 claims
    // and there are enough overall; the others stay single chips.
    final byGroup = <String, List<({String text, ClaimRule? rule})>>{};
    for (final c in claims) {
      if (c.rule != null) (byGroup[c.rule!.group] ??= []).add(c);
    }
    final grouped = claims.length >= 4
        ? (byGroup.entries.where((e) => e.value.length >= 2).toList()..sort(
            (a, b) => (db.claimRules.groups[a.key]?.order ?? 99).compareTo(db.claimRules.groups[b.key]?.order ?? 99),
          ))
        : <MapEntry<String, List<({String text, ClaimRule? rule})>>>[];
    final groupedClaims = {for (final g in grouped) ...g.value.map((c) => c.text)};
    final loose = claims.where((c) => !groupedClaims.contains(c.text)).toList()
      ..sort((a, b) => a.text.length.compareTo(b.text.length));

    final peakGreen = SeasonPalette.color(SeasonState.peakSeason, theme.brightness);
    final starch = r.number('$base.macros_per_100g.starch_g');
    final carbs = r.number('$base.macros_per_100g.carbs_g');
    final sugars = r.number('$base.macros_per_100g.sugars_g') ?? 0;
    // per-product note (macros_per_100g.carbs_note = glossary id), e.g. inulin
    final ownNote = r.at('$base.macros_per_100g.carbs_note') as String?;
    final itemCarbsNote = ownNote != null && db.glossary[ownNote] != null ? ownNote : null;
    final carbsNoteId = itemCarbsNote ?? db.carbsNoteGlossary;
    final showCarbsNote =
        itemCarbsNote != null ||
        starch != null &&
            carbs != null &&
            starch >= db.carbsNoteMinStarch &&
            carbs - starch - sugars >= db.carbsNoteMinGap &&
            db.glossary[db.carbsNoteGlossary] != null;

    return _Section(
      id: DetailSection.nutrition,
      title: s.secNutrition,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextWithHelp(
            r.number('$base.edible_portion_percentage') == null
                ? s.per100g
                : '${s.per100g} ${s.ediblePortion(r.number('$base.edible_portion_percentage')!.round())}',
            helpIds: const ['edible_portion'],
            style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              macro('kcal', kcal, '', const ['kcal']),
              macro(s.carbs, r.number('$base.macros_per_100g.carbs_g'), ' g', const ['sugars']),
              macro(s.proteins, r.number('$base.macros_per_100g.proteins_g'), ' g', const ['proteins']),
              macro(s.fats, r.number('$base.macros_per_100g.fats_g'), ' g', const ['fats']),
              macro(s.fiber, r.number('$base.macros_per_100g.fiber_g'), ' g', const ['fiber']),
            ],
          ),
          // starchy products from the CREA/BDA tables: carbohydrates are
          // monosaccharide equivalents (starch x 1.1), so they exceed
          // starch + sugars; short note + "?" (rule in metadata.macros_note)
          if (showCarbsNote)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextWithHelp(
                (db.glossary[carbsNoteId]!.footnote ?? db.glossary[carbsNoteId]!.short).of(lang),
                helpIds: [carbsNoteId],
                helpSize: 14,
                style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, fontStyle: FontStyle.italic),
              ),
            ),
          if (claims.isNotEmpty) ...[
            SubHeading(s.nutritionClaims, icon: 'detail.nutrition_claims', helpIds: const ['nutrition_claims']),
            if (loose.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(spacing: 6, runSpacing: 6, children: [for (final c in loose) claimChip(c.text, c.rule)]),
              ),
            for (final g in grouped)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                // "Low in:  [Calories] [Sugars]" on the same line
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${db.claimRules.groups[g.key]?.label.of(lang) ?? g.key}:',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    for (final c in g.value) claimChip(c.rule!.nutrientLabel.of(lang), c.rule),
                  ],
                ),
              ),
          ],
          if (micros.isNotEmpty) ...[
            SubHeading(s.vitaminsMinerals, icon: 'detail.vitamins_minerals', field: '$base.vitamins'),
            for (final m in micros.take(8))
              Builder(
                builder: (context) {
                  // The nutrient cited by an EU claim stands out (Peak green).
                  final claimed = toneOf.containsKey(m['key']);
                  final key = m['key'] as String?;
                  // uniform short name from the database ("Vitamin A", not "Vitamin A (Retinol…)")
                  final name =
                      db.claimRules.nutrientNames[key]?.of(lang) ??
                      '${lang == AppLanguage.en ? (m['name_en'] ?? m['name']) : m['name']}'.replaceAll(
                        RegExp(r'\s*\([^)]*\)'),
                        '',
                      );
                  final pct = (m['percent_nrv'] as num).round();
                  final weight = claimed ? FontWeight.w800 : FontWeight.w600;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(fontWeight: weight),
                          ),
                        ),
                        SizedBox(
                          width: 92,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (pct / 100).clamp(0.0, 1.0).toDouble(),
                              minHeight: 7,
                              color: claimed ? peakGreen : cs.primary.withValues(alpha: 0.45),
                              backgroundColor: cs.surfaceContainerHighest,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 104,
                          child: Text.rich(
                            TextSpan(
                              children: [
                                // actual amount per 100 g, then the % of reference values
                                TextSpan(text: '${_n(m['amount'] as num?)} ${m['unit'] ?? ''} '),
                                TextSpan(
                                  text: '($pct%)',
                                  style: TextStyle(fontWeight: weight, color: claimed ? numberColor(peakGreen) : null),
                                ),
                              ],
                            ),
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
          _BioactiveList(item: item),
        ],
      ),
    );
  }
}

/// First letter in capitals: every visible line starts with one.
String capitalizeFirst(String t) => t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);

class _SustainabilitySection extends StatelessWidget {
  const _SustainabilitySection({required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.watch<SettingsController>().language;
    final r = item.raw;
    const base = 'nutrition_and_sustainability.environmental_footprint';
    final theme = Theme.of(context);
    final carbon = r.number('$base.carbon_kg_co2eq_per_kg');
    final water = r.number('$base.water_l_per_kg');
    final waterMin = r.number('$base.water_reference.min');
    final waterMax = r.number('$base.water_reference.max');
    // What you eat / usually discarded (nutrition_and_sustainability.edible_parts):
    // each line only when the database has it.
    const parts = 'nutrition_and_sustainability.edible_parts';
    final eaten = capitalizeFirst(r.text('$parts.edible').of(lang));
    final discarded = capitalizeFirst(r.text('$parts.discarded').of(lang));
    final hasParts = eaten.isNotEmpty || discarded.isNotEmpty;
    if (carbon == null && water == null && !hasParts) return const SizedBox.shrink();
    final beefC = r.number('$base.sustainability_rating.times_lower_than_beef_carbon')?.toInt();
    final tips = r.text('$base.sustainability_rating.tips').of(lang);
    // sustainability_rating.tips_topic (database) says when the sentence is
    // about greenhouses; until then, a check on the text.
    final topic = r.at('$base.sustainability_rating.tips_topic');
    final greenhouseTip = topic != null
        ? topic == 'greenhouse'
        : RegExp('serra|greenhouse', caseSensitive: false).hasMatch(r.text('$base.sustainability_rating.tips').it);

    // Same height for both boxes (IntrinsicHeight + stretch): the
    // content stays at the top, extra space goes to the bottom.
    Widget tile(String icon, String title, String value, String label, Color color, String help, {String? range}) =>
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SlotIcon(icon, color: color),
                const SizedBox(height: 6),
                Text(value, style: theme.textTheme.titleMedium, semanticsLabel: '$title: $value'),
                // min-max of the values found (no number of studies: see help text)
                if (range != null)
                  Text(range, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                const SizedBox(height: 2),
                TextWithHelp(
                  label,
                  helpIds: [help],
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: Color.lerp(color, theme.colorScheme.onSurface, 0.25),
                  ),
                ),
              ],
            ),
          ),
        );

    final db = context.read<FoodDatabase>();
    // environmental_footprint_method.levels.*.color_hex
    Color level(String? l) => Color(db.footprintColor(l));

    return _Section(
      id: DetailSection.sustainability,
      title: s.secSustainability,
      helpField: 'nutrition_and_sustainability.environmental_footprint',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (carbon != null || water != null)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (carbon != null)
                    tile(
                      'detail.carbon_footprint',
                      s.carbonFootprint,
                      '${carbon.toStringAsFixed(2)} kg CO₂e/kg',
                      r.text('$base.sustainability_rating.carbon_label').of(lang),
                      level(r.at('$base.sustainability_rating.carbon_level') as String?),
                      'carbon_footprint',
                    ),
                  if (carbon != null && water != null) const SizedBox(width: 8),
                  if (water != null)
                    tile(
                      'detail.water_footprint',
                      s.waterFootprint,
                      '${water.round()} L/kg',
                      r.text('$base.sustainability_rating.water_label').of(lang),
                      level(r.at('$base.sustainability_rating.water_level') as String?),
                      'water_footprint',
                      range: waterMin != null && waterMax != null && waterMax > waterMin
                          ? s.waterRange(waterMin.round(), waterMax.round())
                          : null,
                    ),
                ],
              ),
            ),
          if (beefC != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                SlotIcon('detail.beef_comparison', size: 22, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(s.timesLowerBeef(beefC), style: theme.textTheme.bodyMedium)),
              ],
            ),
          ],
          if (tips.isNotEmpty) ...[
            const SizedBox(height: 8),
            TextWithHelp(
              tips,
              helpIds: greenhouseTip ? const ['greenhouse'] : const [],
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
          ],
          if (hasParts) ...[
            SubHeading(
              s.edibleParts,
              icon: 'detail.edible_parts',
              field: parts,
              padding: EdgeInsets.only(top: carbon != null || water != null ? 12 : 0, bottom: 4),
            ),
            for (final (label, text) in [(s.ediblePartsEaten, eaten), (s.ediblePartsDiscarded, discarded)])
              if (text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$label: ',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        TextSpan(text: text),
                      ],
                    ),
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

class _GardenSection extends StatelessWidget {
  const _GardenSection({required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final settings = context.watch<SettingsController>();
    final lang = settings.language;
    final theme = Theme.of(context);
    // The garden calendar exists only for the Italian macro-areas: with
    // another zone (or the generic Mediterranean one) the section is hidden
    // instead of showing the calendar of a different area.
    final areaKey = settings.zone == ClimaticZone.mediterranean ? settings.area.dbKey : null;
    final area = areaKey == null ? const <String, dynamic>{} : item.raw.obj('agricultural_calendar_italy.$areaKey');
    Set<int> months(String k) => {...((area[k] as List?) ?? const []).whereType<num>().map((e) => e.toInt() - 1)};
    final sowing = months('sowing_or_transplant_months');
    final harvest = months('harvest_months');
    final hasCalendar = sowing.isNotEmpty || harvest.isNotEmpty;
    // Field growth stages (field_phenology, EFSA field trials, few products):
    // the user's Italian macro-area, or the EUFIC zone outside Italy; stages
    // without enough observations (null) are skipped.
    final phen = item.raw.obj('field_phenology');
    final phenVariants = [
      for (final v in (phen['variants'] as List?) ?? const [])
        if (v is Map)
          (
            label: LocalizedText.fromJson(v['crop_label']).of(lang),
            stages: [
              for (final st in (v['stages'] as List?) ?? const [])
                if (st is Map)
                  if (((areaKey != null ? st['italy'] : st['eufic_zones']) as Map?)?[areaKey ?? settings.zone.code]
                      case final Map cell)
                    (
                      key: '${st['stage']}',
                      label: LocalizedText.fromJson(st['label']).of(lang),
                      months: {...((cell['months'] as List?) ?? const []).whereType<num>().map((m) => m.toInt() - 1)},
                    ),
            ].where((e) => e.months.isNotEmpty).toList(),
          ),
    ].where((v) => v.stages.isNotEmpty).toList();
    if (!hasCalendar && phenVariants.isEmpty) return const SizedBox.shrink();
    // One row per phase the database knows (only the non-empty ones); the
    // combined "Sowing / Transplant" row only when there is no detail.
    final seedbed = months('seedbed_sowing_months');
    final direct = months('direct_sowing_months');
    final transplant = months('transplant_months');
    final detailed = seedbed.isNotEmpty || direct.isNotEmpty || transplant.isNotEmpty;
    // extra_phases: [{key, label{it,en}, months[]}] (special processes, if any)
    final extra = [
      for (final e in (area['extra_phases'] as List?) ?? const [])
        if (e is Map)
          (
            label: LocalizedText.fromJson(e['label']).of(lang),
            months: {...((e['months'] as List?) ?? const []).whereType<num>().map((m) => m.toInt() - 1)},
          ),
    ];
    final notes = LocalizedText.fromJson(area['cultivation_notes']).of(lang);

    Widget bar(String label, Set<int> on, Color color) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          SizedBox(width: 110, child: Text(label, style: theme.textTheme.labelMedium)),
          Expanded(
            child: Row(
              children: [
                for (var m = 0; m < 12; m++)
                  Expanded(
                    child: Container(
                      height: 16,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        color: on.contains(m) ? color : theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    return _Section(
      id: DetailSection.garden,
      title: s.secGarden,
      helpField: 'agricultural_calendar_italy',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (areaKey != null)
            _AreaLabel(text: s.area(settings.area), area: settings.area)
          else
            _AreaLabel(text: s.zone(settings.zone), zone: settings.zone),
          const SizedBox(height: 6),
          if (hasCalendar)
            const Row(
              children: [
                SizedBox(width: 110),
                Expanded(child: _MonthInitials()),
              ],
            ),
          if (detailed) ...[
            if (seedbed.isNotEmpty) bar(s.seedbedSowing, seedbed, const Color(0xFFBCAAA4)),
            if (direct.isNotEmpty) bar(s.directSowing, direct, const Color(0xFF8D6E63)),
            if (transplant.isNotEmpty) bar(s.transplant, transplant, const Color(0xFF6D4C41)),
          ] else if (sowing.isNotEmpty)
            bar(s.sowing, sowing, const Color(0xFF8D6E63)),
          for (final e in extra)
            if (e.months.isNotEmpty && e.label.isNotEmpty) bar(e.label, e.months, const Color(0xFF7E57C2)),
          if (harvest.isNotEmpty) bar(s.harvest, harvest, const Color(0xFF43A047)),
          if (notes.isNotEmpty) ...[const SizedBox(height: 10), Para(notes)],
          if (phenVariants.isNotEmpty) ...[
            SubHeading(
              s.fieldPhenology,
              icon: 'detail.field_phenology',
              field: 'field_phenology',
              padding: EdgeInsets.only(top: hasCalendar ? 12 : 0, bottom: 2),
            ),
            const Row(
              children: [
                SizedBox(width: 110),
                Expanded(child: _MonthInitials()),
              ],
            ),
            for (final v in phenVariants) ...[
              if (phenVariants.length > 1 && v.label.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(v.label, style: theme.textTheme.labelLarge),
                ),
              for (final st in v.stages) bar(st.label, st.months, _stageColor(st.key)),
            ],
          ],
        ],
      ),
    );
  }
}

/// Bar colour of a field growth stage (sowing and harvest as in the garden calendar).
Color _stageColor(String stage) => switch (stage) {
  'sowing' => const Color(0xFF8D6E63),
  'emergence' => const Color(0xFF9CCC65),
  'flowering' => const Color(0xFFEC407A),
  'ripeness' => const Color(0xFFFFA000),
  'harvest' => const Color(0xFF43A047),
  _ => const Color(0xFF7E57C2),
};

/// "Allergens" section: the EU allergens (Reg. 1169/2011 Annex II) of the
/// product; the whole section is hidden when there are none.
class _AllergensSection extends StatelessWidget {
  const _AllergensSection({required this.item});
  final FoodItem item;

  static const _field = 'nutrition_and_sustainability.allergens_eu';

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final db = context.read<FoodDatabase>();
    final lang = context.watch<SettingsController>().language;
    final cs = Theme.of(context).colorScheme;
    final allergens = item.raw.list(_field).whereType<Map>().toList();
    if (allergens.isEmpty) return const SizedBox.shrink();
    return _Section(
      id: DetailSection.allergens,
      title: s.secAllergens,
      helpField: _field,
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final a in allergens)
            TagPill(
              text:
                  (a['name'] is Map
                          ? LocalizedText.fromJson(a['name'])
                          : db.vocab('$_field.annex_ii_number', '${a['annex_ii_number']}'))
                      .of(lang),
              background: const Color(0xFFF9A825).withValues(alpha: 0.18),
              foreground: Color.lerp(const Color(0xFFF9A825), cs.onSurface, 0.45),
              // gluten has its own "?" next to the cereal pill
              trailing: a['annex_ii_number'] == 1 ? const HelpButton(ids: ['gluten'], size: 16) : null,
            ),
        ],
      ),
    );
  }
}

/// Bioactive compounds (carotenoids, flavonoids, polyphenols) per 100 g,
/// grouped by family, inside "Nutritional Values"; nothing if none.
class _BioactiveList extends StatelessWidget {
  const _BioactiveList({required this.item});
  final FoodItem item;

  static const _groupField = 'nutrition_and_sustainability.bioactive_compounds.group';

  // Fallback until the database links each group to its "?" entry.
  static const _groupHelp = {'carotenoidi': 'carotenoids', 'flavonoidi': 'flavonoids'};

  static String _n(num v) => v >= 100
      ? v.toStringAsFixed(0)
      : v >= 10
      ? v.toStringAsFixed(1).replaceAll('.0', '')
      : v.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final db = context.read<FoodDatabase>();
    final lang = context.watch<SettingsController>().language;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final compounds = item.raw.list('nutrition_and_sustainability.bioactive_compounds').whereType<Map>().toList();
    if (compounds.isEmpty) return const SizedBox.shrink();

    String nameOf(Map c) => ((lang == AppLanguage.en ? c['name_en'] : null) ?? c['name'] ?? '').toString();
    // compound names in Title Case ("Acido Ferulico", "Quercetina, Miricetina");
    // short connecting words stay lowercase, chemical prefixes (5-, (-)-) unchanged
    const small = {'di', 'e', 'del', 'della', 'dei', 'delle', 'and', 'of', 'the'};
    String? main(Map c) {
      final t = (lang == AppLanguage.en ? c['main_compounds_en'] : c['main_compounds'])?.toString().trim();
      if (t == null || t.isEmpty) return null;
      var first = true;
      return t.replaceAllMapped(RegExp(r'[A-Za-zÀ-ÿ]+'), (m) {
        final w = m[0]!;
        final start = m.start == 0 || RegExp(r'[\s,(]').hasMatch(t[m.start - 1]);
        final out = !start || (!first && small.contains(w.toLowerCase())) ? w : w[0].toUpperCase() + w.substring(1);
        first = false;
        return out;
      });
    }

    final amountStyle = theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600);
    final subStyle = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    String amount(Map c) => c['amount'] is num ? '${_n(c['amount'] as num)} ${c['unit'] ?? ''}' : '';

    final groups = <String, List<Map>>{};
    for (final c in compounds) {
      (groups[(c['group'] ?? '').toString()] ??= []).add(c);
    }

    final rows = <Widget>[];
    for (final g in groups.entries) {
      final label = db.vocab(_groupField, g.key).of(lang);
      // a group with a single compound of the same name: one row
      final single = g.value.length == 1 && nameOf(g.value.first).toLowerCase() == label.toLowerCase();
      rows.add(
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextWithHelp(
                  label,
                  helpIds: [db.vocabGlossary(_groupField, g.key) ?? _groupHelp[g.key] ?? 'polyphenols'],
                  helpSize: 14,
                  style: theme.textTheme.labelLarge?.copyWith(color: cs.primary, fontWeight: FontWeight.w700),
                ),
              ),
              if (single) Text(amount(g.value.first), style: amountStyle),
            ],
          ),
        ),
      );
      if (single) {
        if (main(g.value.first) != null) rows.add(Text(main(g.value.first)!, style: subStyle));
        continue;
      }
      for (final c in g.value) {
        rows.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nameOf(c), style: theme.textTheme.bodyMedium),
                      if (main(c) != null) Text(main(c)!, style: subStyle),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(amount(c), style: amountStyle),
              ],
            ),
          ),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SubHeading(s.bioactive, icon: 'detail.bioactive', field: 'nutrition_and_sustainability.bioactive_compounds'),
        ...rows,
      ],
    );
  }
}

class _CuriositiesSection extends StatelessWidget {
  const _CuriositiesSection({required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.watch<SettingsController>().language;
    final r = item.raw;
    final benefits = r.text('nutrition_and_sustainability.health_benefits_and_curiosities').of(lang);
    final waste = r.text('nutrition_and_sustainability.culinary_waste_reduction').of(lang);
    if (benefits.isEmpty && waste.isEmpty) return const SizedBox.shrink();
    // help_refs: "?" entries for terms the text mentions (e.g. favism for fava)
    Widget para(String text, String field) {
      final ids = [
        for (final h in r.list('help_refs').whereType<Map>())
          if ((h['fields'] as List?)?.contains(field) ?? false) h['glossary_id'].toString(),
      ];
      if (ids.isEmpty) return Para(text);
      return TextWithHelp(text, helpIds: ids, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.4));
    }

    return _Section(
      id: DetailSection.curiosities,
      title: s.secCuriosities,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (benefits.isNotEmpty) ...[
            SubHeading(s.curiosities, icon: 'detail.curiosities'),
            para(benefits, 'nutrition_and_sustainability.health_benefits_and_curiosities'),
          ],
          if (waste.isNotEmpty) ...[
            // target of the "Zero Waste" link in the "?" sheets
            SubHeading(
              s.antiWaste,
              key: _DetailScope.of(context)?.anchors['nutrition_and_sustainability.culinary_waste_reduction'],
              icon: 'detail.zero_waste',
            ),
            para(waste, 'nutrition_and_sustainability.culinary_waste_reduction'),
          ],
        ],
      ),
    );
  }
}

class _LinksSection extends StatelessWidget {
  const _LinksSection({required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.watch<SettingsController>().language;
    final links = item.raw.list('sources_by_topic.useful_links').whereType<Map>().toList();
    // The technical note on how the seasonal curve was built
    // (seasonality.curve_basis) stays in the database but is not shown:
    // it read like an internal note.
    if (links.isEmpty) return const SizedBox.shrink();
    return _Section(
      id: DetailSection.links,
      title: s.secLinks,
      helpIds: const ['useful_links'],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final l in links) _SourceTile(link: l, lang: lang)],
      ),
    );
  }
}

/// Row of a useful link ("Topic - Source"): the topic in bold,
/// the source underneath in grey.
class _SourceTile extends StatelessWidget {
  const _SourceTile({required this.link, required this.lang});
  final Map link;
  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    final full = LocalizedText.fromJson(link['title']).of(lang);
    final cut = full.lastIndexOf(' - ');
    return SourceLinkTile(
      title: cut > 0 ? full.substring(0, cut) : full,
      subtitle: cut > 0 ? full.substring(cut + 3) : '',
      url: link['url'] as String?,
      sourceKey: link['source_key'] as String?,
      favicon: link['favicon'] as String?,
    );
  }
}
