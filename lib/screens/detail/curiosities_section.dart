import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/food_item.dart';
import '../../models/glossary.dart';
import '../../providers/detail_layout_controller.dart';
import '../../widgets/detail_parts.dart';
import 'detail_section_card.dart';

/// Benefits, curiosities and zero-waste ideas.
class CuriositiesSection extends StatelessWidget {
  const CuriositiesSection({super.key, required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.lang;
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

    return DetailSectionCard(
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
              key: DetailScope.of(context)?.anchors['nutrition_and_sustainability.culinary_waste_reduction'],
              icon: 'detail.zero_waste',
            ),
            para(waste, 'nutrition_and_sustainability.culinary_waste_reduction'),
          ],
        ],
      ),
    );
  }
}
