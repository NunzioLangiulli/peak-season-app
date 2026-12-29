import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../providers/settings_controller.dart';
import '../widgets/climate_zone_picker.dart';
import '../widgets/icon_medallion.dart';

/// First launch, after the welcome tour (completed or skipped): the user
/// chooses the climate zone and, for the Mediterranean one, the Italian
/// area. Shown once ([SettingsController.climateSetupDone]); afterwards the
/// same choice stays in Settings.
class ClimateSetupScreen extends StatelessWidget {
  const ClimateSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Scrollbar(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 32, 16, 8),
                  children: [
                    const Center(child: IconMedallion('onboarding.climate_zone')),
                    const SizedBox(height: 24),
                    Text(s.climateSetupTitle, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        s.climateSetupBody,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        // headings aligned with the radio buttons
                        child: ClimateZonePicker(headingPadding: EdgeInsets.fromLTRB(20, 20, 20, 4)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: () => context.read<SettingsController>().setClimateSetupDone(true),
                  child: Text(s.onbStart),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
