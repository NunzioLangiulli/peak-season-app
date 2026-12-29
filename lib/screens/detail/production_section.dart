import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/food_repository.dart';
import '../../l10n/format.dart';
import '../../l10n/strings.dart';
import '../../models/app_enums.dart';
import '../../models/food_item.dart';
import '../../models/glossary.dart';
import '../../providers/detail_layout_controller.dart';
import '../../theme/icon_service.dart';
import 'detail_section_card.dart';

/// "Where It Is Grown in Italy": ISTAT production shares by macro-area and
/// top regions (`production_italy`); hidden when the database has no figure.
class ProductionItalySection extends StatelessWidget {
  const ProductionItalySection({super.key, required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.lang;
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
                '${formatNumber(v, lang, decimals: 1)}%',
                textAlign: TextAlign.end,
                style: theme.textTheme.labelLarge,
              ),
            ),
          ],
        ),
      );
    }

    return DetailSectionCard(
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
                  '${formatNumber((r['share_pct'] as num?) ?? 0, lang, decimals: 1)}%',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
          ],
          if (total != null && year != null) ...[
            const SizedBox(height: 10),
            Text(s.productionTotal(formatNumber(total, lang), year), style: theme.textTheme.bodyMedium),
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
