import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/food_repository.dart';
import '../../l10n/strings.dart';
import '../../models/app_enums.dart';
import '../../models/food_item.dart';
import '../../models/glossary.dart';
import '../../widgets/detail_parts.dart';

/// Bioactive compounds (carotenoids, flavonoids, polyphenols) per 100 g,
/// grouped by family, inside "Nutritional Values"; nothing if none.
class BioactiveList extends StatelessWidget {
  const BioactiveList({super.key, required this.item});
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
    final lang = context.lang;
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
