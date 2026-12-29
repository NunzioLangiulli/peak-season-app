import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/food_repository.dart';
import '../../data/seasonality_resolver.dart';
import '../../l10n/strings.dart';
import '../../models/app_enums.dart';
import '../../models/food_item.dart';
import '../../models/glossary.dart';
import '../../models/season_state.dart';
import '../../providers/detail_layout_controller.dart';
import '../../providers/home_controller.dart';
import '../../providers/settings_controller.dart';
import '../../theme/icon_service.dart';
import '../../widgets/calendar_view.dart';
import '../../widgets/detail_parts.dart';
import '../../widgets/seasonality_three_dots.dart';
import 'detail_section_card.dart';

/// Seasonal calendar of the user's zone, with the notes that explain it.
class CalendarSection extends StatelessWidget {
  const CalendarSection({super.key, required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final db = context.read<FoodDatabase>();
    final (resolver, zone, area) = context
        .select<SettingsController, (SeasonalityResolver, ClimaticZone, ItalyMacroArea)>(
          (st) => (st.resolver, st.zone, st.area),
        );
    final month = context.select<HomeController, int>((h) => h.month);
    final calendar = resolver.resolve(item);
    final reference = resolver.reference(item, order: db.referenceOrder);
    final theme = Theme.of(context);
    final italian = zone == ClimaticZone.mediterranean;
    // Long-keeping products: why the season lasts longer than the harvest.
    final availabilityNote = item.raw.text('seasonality.availability_note').of(s.lang);

    return DetailSectionCard(
      id: DetailSection.calendar,
      title: s.seasonCalendar,
      helpLegend: true,
      helpField: italian && area != ItalyMacroArea.euficMediterranean
          ? 'seasonality.italy_macro_areas'
          : 'seasonality.eufic_climatic_zones',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AreaLabel(text: italian ? s.area(area) : s.zone(zone), area: italian ? area : null, zone: zone),
          const SizedBox(height: 8),
          _HighlightedCalendar(calendar: calendar, month: month, height: 22),
          if (availabilityNote.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SlotIcon('detail.availability_note', size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(availabilityNote, style: theme.textTheme.bodySmall?.copyWith(height: 1.35))),
              ],
            ),
          ],
          if (calendar.isApproximate) ...[
            const SizedBox(height: 10),
            TextWithHelp(
              '≈ ${db.vocab('seasonality.estimates', 'estimate').of(s.lang)}: '
              '${db.vocab('seasonality.estimates.from', calendar.sourceKey).of(s.lang)}',
              helpIds: const ['seasonality_estimate'],
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (!calendar.hasData) ...[
            const SizedBox(height: 10),
            const _UnknownNotice(),
            if (reference != null) _ReferenceCalendar(calendar: reference, month: month),
          ],
        ],
      ),
    );
  }
}

/// Calendar of another zone with real data, when the chosen zone has none.
class _ReferenceCalendar extends StatelessWidget {
  const _ReferenceCalendar({required this.calendar, required this.month});
  final SeasonCalendar calendar;
  final int month;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final zone = calendar.sourceKey == 'italy_national'
        ? s.italyNational
        : context
              .read<FoodDatabase>()
              .vocab('seasonality.eufic_climatic_zones', calendar.sourceKey)
              .of(s.lang);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.referenceCalendar(zone), style: theme.textTheme.titleSmall),
          Text(s.referenceNote, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 8),
          Opacity(
            opacity: 0.85,
            child: _HighlightedCalendar(calendar: calendar, month: month, height: 18),
          ),
        ],
      ),
    );
  }
}

/// "Northern Italy" with the outline of Italy and the macro-area filled
/// (assets/icons/italy, from scripts/build_italy_area_icons.py).
class AreaLabel extends StatelessWidget {
  const AreaLabel({super.key, required this.text, this.area, this.zone});
  final String text;
  final ItalyMacroArea? area;

  /// EUFIC zone: mini map of Europe with the zone filled
  /// (assets/icons/zones_map, from scripts/build_europe_map.py), used when
  /// there is no Italian macro-area.
  final ClimaticZone? zone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final file = switch (area) {
      ItalyMacroArea.nord => 'nord',
      ItalyMacroArea.centro => 'centro',
      ItalyMacroArea.sudIsole => 'sud_isole',
      _ => null,
    };
    final ref = file != null ? 'svg:italy/$file' : (zone != null ? 'svg:zones_map/${zone!.code}' : null);
    return Row(
      children: [
        if (ref != null) ...[RefIcon(ref, size: 24, color: theme.colorScheme.primary), const SizedBox(width: 6)],
        Text(text, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ],
    );
  }
}

/// Month initials and dots from January to December, with the vertical
/// pill behind the selected month's column (as in the 12-month view).
class _HighlightedCalendar extends StatelessWidget {
  const _HighlightedCalendar({required this.calendar, required this.month, required this.height});
  final SeasonCalendar calendar;
  final int month;
  final double height;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final col = box.maxWidth / 12;
      return Stack(
        children: [
          Positioned(left: col * month + 1, width: col - 2, top: 0, bottom: 0, child: const MonthHighlightPill()),
          Column(
            children: [
              const SizedBox(height: 3),
              MonthInitials(selected: month),
              const SizedBox(height: 4),
              MonthSquares(calendar: calendar, selected: month, height: height, allIcons: true),
              const SizedBox(height: 2),
            ],
          ),
        ],
      );
    },
  );
}

class MonthInitials extends StatelessWidget {
  const MonthInitials({super.key, this.selected});
  final int? selected;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    return Row(
      children: [
        for (var m = 0; m < 12; m++)
          Expanded(
            child: Center(
              child: Text(
                s.monthInitial(m),
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: m == selected ? FontWeight.w900 : FontWeight.w500,
                  color: m == selected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _UnknownNotice extends StatelessWidget {
  const _UnknownNotice();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SeasonDot(state: SeasonState.unknown, size: 24, showIcon: true),
          const SizedBox(width: 10),
          Expanded(child: Text(s.unknownDescription, style: theme.textTheme.bodySmall?.copyWith(height: 1.4))),
        ],
      ),
    );
  }
}
