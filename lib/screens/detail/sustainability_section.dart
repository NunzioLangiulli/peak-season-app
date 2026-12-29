import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/food_repository.dart';
import '../../l10n/format.dart';
import '../../l10n/strings.dart';
import '../../models/food_item.dart';
import '../../models/glossary.dart';
import '../../providers/detail_layout_controller.dart';
import '../../theme/icon_service.dart';
import '../../widgets/detail_parts.dart';
import 'detail_section_card.dart';

/// Carbon and water footprint, and what is eaten or thrown away.
class SustainabilitySection extends StatelessWidget {
  const SustainabilitySection({super.key, required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.lang;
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

    return DetailSectionCard(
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
