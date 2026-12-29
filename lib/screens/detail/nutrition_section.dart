import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/food_repository.dart';
import '../../l10n/strings.dart';
import '../../models/app_enums.dart';
import '../../models/food_item.dart';
import '../../models/glossary.dart';
import '../../models/nutrition_claims.dart';
import '../../models/season_state.dart';
import '../../providers/detail_layout_controller.dart';
import '../../theme/app_theme.dart';
import '../../theme/season_palette.dart';
import '../../widgets/detail_parts.dart';
import 'bioactive_list.dart';
import 'detail_section_card.dart';

/// Macronutrients, EU claims, vitamins and minerals per 100 g.
class NutritionSection extends StatelessWidget {
  const NutritionSection({super.key, required this.item});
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
    final lang = context.lang;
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

    return DetailSectionCard(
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
          BioactiveList(item: item),
        ],
      ),
    );
  }
}
