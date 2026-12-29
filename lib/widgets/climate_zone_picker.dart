import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/food_repository.dart';
import '../l10n/strings.dart';
import '../models/app_enums.dart';
import '../providers/settings_controller.dart';
import 'help_button.dart';
import 'option_heading.dart';
import 'radio_options.dart';

/// Climate zone and, for the Mediterranean one, the Italian area. Shared by
/// Settings and the first-launch screen, so both look the same.
class ClimateZonePicker extends StatelessWidget {
  const ClimateZonePicker({super.key, this.headingPadding = OptionHeading.settingsPadding});

  final EdgeInsets headingPadding;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final settings = context.read<SettingsController>();
    final (zone, area) = context.select<SettingsController, (ClimaticZone, ItalyMacroArea)>((st) => (st.zone, st.area));
    final countries = context.read<FoodDatabase>().zoneCountries;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OptionHeading(
          s.climateZone,
          sub: s.climateZoneSub,
          help: const HelpButton(field: 'seasonality.eufic_climatic_zones'),
          padding: headingPadding,
        ),
        RadioOptions(
          values: ClimaticZone.values,
          selected: zone,
          onChanged: settings.setZone,
          title: s.zone,
          subtitle: (z) => (countries[z] ?? const []).map(s.country).join(', '),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          child: zone != ClimaticZone.mediterranean
              ? const SizedBox(width: double.infinity)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OptionHeading(
                      s.macroArea,
                      sub: s.macroAreaSub,
                      help: const HelpButton(ids: ['italy_macro_areas']),
                      padding: headingPadding,
                    ),
                    RadioOptions(
                      values: ItalyMacroArea.values,
                      selected: area,
                      onChanged: settings.setArea,
                      title: s.area,
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
