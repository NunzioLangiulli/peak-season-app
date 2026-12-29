import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../providers/detail_layout_controller.dart';
import 'detail_section_card.dart';

/// Placeholder: the recipes are not in the database yet.
class RecipesSection extends StatelessWidget {
  const RecipesSection({super.key});

  @override
  Widget build(BuildContext context) => DetailSectionCard(
    id: DetailSection.recipes,
    title: context.s.secRecipes,
    child: Text(context.s.recipesSoon, style: Theme.of(context).textTheme.bodyMedium),
  );
}
