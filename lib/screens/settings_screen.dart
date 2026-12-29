import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../providers/settings_controller.dart';
import '../widgets/climate_zone_picker.dart';
import '../widgets/detail_parts.dart';
import '../widgets/option_heading.dart';
import '../widgets/pill_nav_bar.dart';
import 'detail_sections_screen.dart';
import 'settings/about_settings.dart';
import 'settings/appearance_settings.dart';
import 'settings/notification_settings.dart';
import 'settings/settings_tile.dart';

/// TAB 3 — Settings.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      appBar: AppBar(title: Text(s.tabSettings)),
      body: ListView(
        padding: EdgeInsets.only(bottom: PillNavBar.overlap(context)),
        children: [
          const AppearanceSettings(),
          const ClimateZonePicker(),
          const _ApproximateSwitch(),
          const NotificationSettings(),
          OptionHeading(s.secFoodPage),
          SettingsTile.page(
            icon: 'settings.detail_sections',
            title: s.detailSections,
            subtitle: s.detailSectionsSub,
            page: const DetailSectionsScreen(),
          ),
          const AboutSettings(),
        ],
      ),
    );
  }
}

/// "Show ≈ estimates when a zone has no data of its own".
class _ApproximateSwitch extends StatelessWidget {
  const _ApproximateSwitch();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      title: TextWithHelp(s.approxSetting, helpIds: const ['seasonality_estimate'], helpSize: 18),
      subtitle: Text(s.approxSettingSub),
      value: context.select<SettingsController, bool>((st) => st.allowApproximate),
      onChanged: context.read<SettingsController>().setAllowApproximate,
    );
  }
}
