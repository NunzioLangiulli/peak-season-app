import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/food_repository.dart';
import '../models/food_item.dart';
import '../models/glossary.dart';
import '../providers/detail_layout_controller.dart';
import '../theme/screen_edges.dart';
import '../widgets/section_links.dart';
import 'detail/allergens_section.dart';
import 'detail/buy_store_section.dart';
import 'detail/calendar_section.dart';
import 'detail/curiosities_section.dart';
import 'detail/detail_gallery.dart';
import 'detail/detail_header.dart';
import 'detail/detail_section_card.dart';
import 'detail/garden_section.dart';
import 'detail/links_section.dart';
import 'detail/nutrition_section.dart';
import 'detail/production_section.dart';
import 'detail/recipes_section.dart';
import 'detail/sustainability_section.dart';
import 'detail/varieties_section.dart';

/// Product page: gallery, category, name and actions, then the sections of
/// `screens/detail/` in the order and mode chosen in Settings.
class FoodDetailScreen extends StatefulWidget {
  const FoodDetailScreen({super.key, required this.itemId});
  final String itemId;

  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends State<FoodDetailScreen> {
  static const _photoHeight = 300.0;

  late final FoodItem _item = context.read<FoodDatabase>().byId[widget.itemId]!;

  /// Sections built so far. The first ones fill the screen; the others follow
  /// one per frame, so opening the page does not stall its transition.
  final _built = ValueNotifier(3);

  /// Section that a "?" link asked to open (see [SectionLinks]).
  final _openRequest = ValueNotifier<DetailSection?>(null);

  /// Places a "?" link can scroll to, by database field.
  final _anchors = {for (final f in _linkTargets.keys) f: GlobalKey()};

  /// Fields a glossary `section_links` can point to, with their section.
  static const _linkTargets = {'nutrition_and_sustainability.culinary_waste_reduction': DetailSection.curiosities};

  @override
  void initState() {
    super.initState();
    _buildNextSection();
  }

  void _buildNextSection() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || _built.value >= DetailSection.values.length) return;
    _built.value++;
    _buildNextSection();
  });

  @override
  void dispose() {
    _built.dispose();
    _openRequest.dispose();
    super.dispose();
  }

  bool _canOpen(String field) {
    final section = _linkTargets[field];
    return section != null &&
        context.read<DetailLayoutController>().modeOf(section) != SectionMode.hidden &&
        !_item.raw.text(field).isEmpty;
  }

  void _open(String field) {
    _openRequest.value = _linkTargets[field];
    // after the sheet has closed and the section has opened
    Future.delayed(const Duration(milliseconds: 320), () {
      if (!mounted) return;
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

  Widget _section(DetailSection id) => switch (id) {
    DetailSection.calendar => CalendarSection(item: _item),
    DetailSection.varieties => VarietiesSection(item: _item),
    DetailSection.productionItaly => ProductionItalySection(item: _item),
    DetailSection.buyStore => BuyStoreSection(item: _item),
    DetailSection.nutrition => NutritionSection(item: _item),
    DetailSection.allergens => AllergensSection(item: _item),
    DetailSection.sustainability => SustainabilitySection(item: _item),
    DetailSection.garden => GardenSection(item: _item),
    DetailSection.curiosities => CuriositiesSection(item: _item),
    DetailSection.recipes => const RecipesSection(),
    DetailSection.links => LinksSection(item: _item),
  };

  @override
  Widget build(BuildContext context) {
    final sections = context.watch<DetailLayoutController>().visibleOrder;
    final theme = Theme.of(context);
    const side = EdgeInsets.symmetric(horizontal: 16);

    final page = CustomScrollView(
      slivers: [
        // The pinned bar is only as tall as the status bar, so the system
        // icons stay readable without a full-width toolbar.
        SliverAppBar(
          pinned: true,
          stretch: true,
          expandedHeight: _photoHeight,
          toolbarHeight: 0,
          automaticallyImplyLeading: false,
          backgroundColor: (theme.brightness == Brightness.dark ? Colors.black : const Color(0xFFF3F5EE))
              .withValues(alpha: 0.86),
          flexibleSpace: FlexibleSpaceBar(background: DetailGallery(item: _item)),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverToBoxAdapter(child: DetailHeader(item: _item)),
        ),
        // One sliver per section: those off screen are laid out (a "?" link
        // can scroll to them) but not painted, and scrolling repaints none.
        for (final (i, id) in sections.indexed)
          SliverPadding(
            key: ValueKey(id),
            padding: side,
            sliver: SliverToBoxAdapter(
              child: ValueListenableBuilder(
                valueListenable: _built,
                builder: (_, built, section) => i < built ? section! : const SizedBox.shrink(),
                child: RepaintBoundary(child: _section(id)),
              ),
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: safeBottomPadding(context))),
      ],
    );

    return DetailScope(
      openRequest: _openRequest,
      anchors: _anchors,
      child: SectionLinks(
        canOpen: _canOpen,
        open: _open,
        child: Scaffold(
          body: BottomEdgeFade(
            // Android goes back with the system gesture or buttons: no
            // on-screen button.
            child: theme.platform == TargetPlatform.iOS
                ? _FloatingBackButton(hideAfter: _photoHeight, child: page)
                : page,
          ),
        ),
      ),
    );
  }
}

/// iOS: small round back button over the photo, which fades out once the
/// photo ([hideAfter] tall) has scrolled away. The edge swipe always works.
class _FloatingBackButton extends StatefulWidget {
  const _FloatingBackButton({required this.hideAfter, required this.child});
  final double hideAfter;
  final Widget child;

  @override
  State<_FloatingBackButton> createState() => _FloatingBackButtonState();
}

class _FloatingBackButtonState extends State<_FloatingBackButton> {
  bool _visible = true;

  bool _onScroll(ScrollNotification n) {
    if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
      final visible = n.metrics.pixels < widget.hideAfter - MediaQuery.paddingOf(context).top - 56;
      if (visible != _visible) setState(() => _visible = visible);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      NotificationListener<ScrollNotification>(onNotification: _onScroll, child: widget.child),
      Positioned(
        top: MediaQuery.paddingOf(context).top + 6,
        left: 6,
        child: IgnorePointer(
          ignoring: !_visible,
          child: AnimatedOpacity(
            opacity: _visible ? 1 : 0,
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
  );
}
