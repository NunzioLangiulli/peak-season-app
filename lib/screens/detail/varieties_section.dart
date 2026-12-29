import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/food_item.dart';
import '../../models/glossary.dart';
import '../../providers/detail_layout_controller.dart';
import '../../theme/app_theme.dart';
import '../../theme/icon_service.dart';
import '../../widgets/detail_parts.dart';
import 'detail_section_card.dart';

/// PDO/PGI products, notable varieties and traditional (PAT) products.
class VarietiesSection extends StatelessWidget {
  const VarietiesSection({super.key, required this.item});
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

    return DetailSectionCard(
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
