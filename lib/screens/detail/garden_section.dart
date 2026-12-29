import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../models/app_enums.dart';
import '../../models/food_item.dart';
import '../../models/glossary.dart';
import '../../providers/detail_layout_controller.dart';
import '../../providers/settings_controller.dart';
import '../../widgets/detail_parts.dart';
import 'calendar_section.dart';
import 'detail_section_card.dart';

/// Sowing and harvest months, and the growth stages seen in the field.
class GardenSection extends StatelessWidget {
  const GardenSection({super.key, required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = s.lang;
    final (zone, area) = context.select<SettingsController, (ClimaticZone, ItalyMacroArea)>((st) => (st.zone, st.area));
    final theme = Theme.of(context);
    // The garden calendar exists only for the Italian macro-areas: with
    // another zone (or the generic Mediterranean one) the section is hidden
    // instead of showing the calendar of a different area.
    final areaKey = zone == ClimaticZone.mediterranean ? area.dbKey : null;
    final calendar = areaKey == null ? const <String, dynamic>{} : item.raw.obj('agricultural_calendar_italy.$areaKey');
    Set<int> months(String phase) => _monthSet(calendar[phase]);
    final sowing = months('sowing_or_transplant_months');
    final harvest = months('harvest_months');
    final hasCalendar = sowing.isNotEmpty || harvest.isNotEmpty;
    // Field growth stages (field_phenology, EFSA field trials, few products):
    // the user's Italian macro-area, or the EUFIC zone outside Italy; stages
    // without enough observations (null) are skipped.
    final phen = item.raw.obj('field_phenology');
    final phenVariants = [
      for (final v in (phen['variants'] as List?) ?? const [])
        if (v is Map)
          (
            label: LocalizedText.fromJson(v['crop_label']).of(lang),
            stages: [
              for (final st in (v['stages'] as List?) ?? const [])
                if (st is Map)
                  if (((areaKey != null ? st['italy'] : st['eufic_zones']) as Map?)?[areaKey ?? zone.code]
                      case final Map cell)
                    (
                      key: '${st['stage']}',
                      label: LocalizedText.fromJson(st['label']).of(lang),
                      months: _monthSet(cell['months']),
                    ),
            ].where((e) => e.months.isNotEmpty).toList(),
          ),
    ].where((v) => v.stages.isNotEmpty).toList();
    if (!hasCalendar && phenVariants.isEmpty) return const SizedBox.shrink();
    // One row per phase the database knows (only the non-empty ones); the
    // combined "Sowing / Transplant" row only when there is no detail.
    final seedbed = months('seedbed_sowing_months');
    final direct = months('direct_sowing_months');
    final transplant = months('transplant_months');
    final detailed = seedbed.isNotEmpty || direct.isNotEmpty || transplant.isNotEmpty;
    // extra_phases: [{key, label{it,en}, months[]}] (special processes, if any)
    final extra = [
      for (final e in (calendar['extra_phases'] as List?) ?? const [])
        if (e is Map)
          (
            label: LocalizedText.fromJson(e['label']).of(lang),
            months: _monthSet(e['months']),
          ),
    ];
    final notes = LocalizedText.fromJson(calendar['cultivation_notes']).of(lang);

    Widget bar(String label, Set<int> on, Color color) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          SizedBox(width: _labelWidth, child: Text(label, style: theme.textTheme.labelMedium)),
          Expanded(
            child: Row(
              children: [
                for (var m = 0; m < 12; m++)
                  Expanded(
                    child: Container(
                      height: 16,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        color: on.contains(m) ? color : theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    return DetailSectionCard(
      id: DetailSection.garden,
      title: s.secGarden,
      helpField: 'agricultural_calendar_italy',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (areaKey != null)
            AreaLabel(text: s.area(area), area: area)
          else
            AreaLabel(text: s.zone(zone), zone: zone),
          const SizedBox(height: 6),
          if (hasCalendar)
            const _Initials(),
          if (detailed) ...[
            if (seedbed.isNotEmpty) bar(s.seedbedSowing, seedbed, const Color(0xFFBCAAA4)),
            if (direct.isNotEmpty) bar(s.directSowing, direct, const Color(0xFF8D6E63)),
            if (transplant.isNotEmpty) bar(s.transplant, transplant, const Color(0xFF6D4C41)),
          ] else if (sowing.isNotEmpty)
            bar(s.sowing, sowing, const Color(0xFF8D6E63)),
          for (final e in extra)
            if (e.months.isNotEmpty && e.label.isNotEmpty) bar(e.label, e.months, const Color(0xFF7E57C2)),
          if (harvest.isNotEmpty) bar(s.harvest, harvest, const Color(0xFF43A047)),
          if (notes.isNotEmpty) ...[const SizedBox(height: 10), Para(notes)],
          if (phenVariants.isNotEmpty) ...[
            SubHeading(
              s.fieldPhenology,
              icon: 'detail.field_phenology',
              field: 'field_phenology',
              padding: EdgeInsets.only(top: hasCalendar ? 12 : 0, bottom: 2),
            ),
            const _Initials(),
            for (final v in phenVariants) ...[
              if (phenVariants.length > 1 && v.label.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(v.label, style: theme.textTheme.labelLarge),
                ),
              for (final st in v.stages) bar(st.label, st.months, _stageColor(st.key)),
            ],
          ],
        ],
      ),
    );
  }
}

const _labelWidth = 110.0;

/// Month initials above the bars.
class _Initials extends StatelessWidget {
  const _Initials();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      SizedBox(width: _labelWidth),
      Expanded(child: MonthInitials()),
    ],
  );
}

/// Months of the database (1-12) as indices (0-11).
Set<int> _monthSet(Object? json) => {
  for (final m in (json as List?) ?? const [])
    if (m is num) m.toInt() - 1,
};

/// Bar colour of a field growth stage (sowing and harvest as in the garden calendar).
Color _stageColor(String stage) => switch (stage) {
  'sowing' => const Color(0xFF8D6E63),
  'emergence' => const Color(0xFF9CCC65),
  'flowering' => const Color(0xFFEC407A),
  'ripeness' => const Color(0xFFFFA000),
  'harvest' => const Color(0xFF43A047),
  _ => const Color(0xFF7E57C2),
};
