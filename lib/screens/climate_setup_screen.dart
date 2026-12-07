import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../providers/settings_controller.dart';
import '../theme/icon_service.dart';
import '../widgets/climate_zone_picker.dart';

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

    // Same headings as in Settings, aligned with the radio buttons.
    Widget header(String text, {String? sub, Widget? help}) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: text),
                if (help != null) WidgetSpan(alignment: PlaceholderAlignment.middle, child: help),
              ],
            ),
            style: theme.textTheme.titleSmall?.copyWith(color: cs.primary),
          ),
          if (sub != null) ...[
            const SizedBox(height: 2),
            Text(sub, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
          ],
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Scrollbar(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 32, 16, 8),
                  children: [
                    Center(
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary.withValues(alpha: 0.14)),
                        alignment: Alignment.center,
                        child: SlotIcon('onboarding.climate_zone', size: 52, color: cs.primary),
                      ),
                    ),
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
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ClimateZonePicker(header: header),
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
