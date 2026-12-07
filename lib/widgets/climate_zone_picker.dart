import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/food_repository.dart';
import '../l10n/strings.dart';
import '../models/app_enums.dart';
import '../providers/settings_controller.dart';
import 'help_button.dart';

/// Heading of a group of options: title, optional subtitle and "?".
typedef SectionHeader = Widget Function(String text, {String? sub, Widget? help});

/// Climate zone and, for the Mediterranean one, the Italian area. Shared by
/// Settings and the first-launch screen, so both look the same.
class ClimateZonePicker extends StatelessWidget {
  const ClimateZonePicker({super.key, required this.header});

  final SectionHeader header;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final st = context.watch<SettingsController>();
    final db = context.read<FoodDatabase>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header(
          s.climateZone,
          sub: s.climateZoneSub,
          help: const HelpButton(field: 'seasonality.eufic_climatic_zones'),
        ),
        RadioGroup<ClimaticZone>(
          groupValue: st.zone,
          onChanged: (z) => st.setZone(z!),
          child: Column(
            children: [
              for (final z in ClimaticZone.values)
                RadioListTile<ClimaticZone>(
                  value: z,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  title: Text(s.zone(z)),
                  subtitle: Text(
                    (db.zoneCountries[z] ?? const []).map(s.country).join(', '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          child: st.zone != ClimaticZone.mediterranean
              ? const SizedBox(width: double.infinity)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    header(
                      s.macroArea,
                      sub: s.macroAreaSub,
                      help: const HelpButton(ids: ['italy_macro_areas']),
                    ),
                    RadioGroup<ItalyMacroArea>(
                      groupValue: st.area,
                      onChanged: (a) => st.setArea(a!),
                      child: Column(
                        children: [
                          for (final a in ItalyMacroArea.values)
                            RadioListTile<ItalyMacroArea>(
                              value: a,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                              title: Text(s.area(a)),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
