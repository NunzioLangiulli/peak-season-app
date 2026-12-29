import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/food_repository.dart';
import '../../l10n/strings.dart';
import '../../models/food_item.dart';
import '../../models/glossary.dart';
import '../../providers/detail_layout_controller.dart';
import '../../widgets/help_button.dart';
import '../../widgets/tag_pill.dart';
import 'detail_section_card.dart';

/// "Allergens" section: the EU allergens (Reg. 1169/2011 Annex II) of the
/// product; the whole section is hidden when there are none.
class AllergensSection extends StatelessWidget {
  const AllergensSection({super.key, required this.item});
  final FoodItem item;

  static const _field = 'nutrition_and_sustainability.allergens_eu';

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final db = context.read<FoodDatabase>();
    final lang = context.lang;
    final cs = Theme.of(context).colorScheme;
    final allergens = item.raw.list(_field).whereType<Map>().toList();
    if (allergens.isEmpty) return const SizedBox.shrink();
    return DetailSectionCard(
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
