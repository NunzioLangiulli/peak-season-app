import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/detail_layout_controller.dart';
import '../../theme/icon_service.dart';
import '../../widgets/expandable.dart';
import '../../widgets/help_button.dart';

/// What a "?" link needs inside the page: the section to open and the
/// places to scroll to.
class DetailScope extends InheritedWidget {
  const DetailScope({super.key, required this.openRequest, required this.anchors, required super.child});

  final ValueNotifier<DetailSection?> openRequest;
  final Map<String, GlobalKey> anchors;

  static DetailScope? of(BuildContext context) => context.getInheritedWidgetOfExactType<DetailScope>();

  @override
  bool updateShouldNotify(DetailScope oldWidget) => false;
}

/// Collapsible section box: title (tap to open/close), optional "?"
/// and content. The initial state comes from Settings.
class DetailSectionCard extends StatefulWidget {
  const DetailSectionCard({
    super.key,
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
  State<DetailSectionCard> createState() => _DetailSectionCardState();
}

class _DetailSectionCardState extends State<DetailSectionCard> {
  late bool _open = context.read<DetailLayoutController>().modeOf(widget.id) == SectionMode.open;
  ValueNotifier<DetailSection?>? _request;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _request?.removeListener(_onRequest);
    _request = DetailScope.of(context)?.openRequest?..addListener(_onRequest);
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
                    ExpandArrow(open: _open, color: theme.colorScheme.onSurfaceVariant),
                  ],
                ),
              ),
            ),
            Expandable(
              open: _open,
              child: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 12, 16), child: widget.child),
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
