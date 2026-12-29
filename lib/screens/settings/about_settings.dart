import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_info.dart';
import '../../data/food_repository.dart';
import '../../data/update_checker.dart';
import '../../l10n/strings.dart';
import '../../widgets/link_text.dart';
import '../../widgets/option_heading.dart';
import '../onboarding_screen.dart';
import '../sustainable_diet_screen.dart';
import 'settings_tile.dart';

/// Tour, versions, updates, repositories and licence.
class AboutSettings extends StatelessWidget {
  const AboutSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final db = context.read<FoodDatabase>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OptionHeading(s.about),
        SettingsTile.page(
          icon: 'settings.tour',
          title: s.tourTitle,
          subtitle: s.tourSub,
          page: const OnboardingScreen(fromSettings: true),
        ),
        SettingsTile.page(
          icon: 'settings.sustainable_diet',
          title: s.sustainableDiet,
          subtitle: s.sustainableDietSub,
          page: const SustainableDietScreen(),
        ),
        SettingsTile(icon: 'settings.app_version', title: s.appVersionLabel(appVersion)),
        const _CheckUpdatesTile(),
        SettingsTile(icon: 'settings.database', title: s.databaseVersion(db.version, db.items.length)),
        SettingsTile.repository(title: s.githubApp, subtitle: s.githubAppSub, url: appRepoUrl),
        SettingsTile.repository(title: s.githubDatabase, subtitle: s.githubDatabaseSub, url: databaseRepoUrl),
        SettingsTile(icon: 'settings.license', title: s.licenseTitle, subtitle: s.licenseSub),
      ],
    );
  }
}

/// "Check for Updates": asks GitHub for the latest release and, if it is
/// newer than this app, offers to open its page (APK and .ipa are there).
class _CheckUpdatesTile extends StatefulWidget {
  const _CheckUpdatesTile();

  @override
  State<_CheckUpdatesTile> createState() => _CheckUpdatesTileState();
}

class _CheckUpdatesTileState extends State<_CheckUpdatesTile> {
  bool _checking = false;

  Future<void> _check() async {
    final s = context.s;
    setState(() => _checking = true);
    LatestRelease? found;
    try {
      found = await fetchLatestRelease();
    } catch (_) {
      // offline or GitHub not reachable: the dialog says so
    }
    if (!mounted) return;
    setState(() => _checking = false);
    final release = found;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: release != null && release.isNewer ? Text(s.updateAvailableTitle) : null,
        content: Text(
          release == null
              ? s.updateError
              : release.isNewer
              ? s.updateAvailableBody(release.version, appVersion)
              : s.upToDate(appVersion),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.close)),
          if (release != null && release.isNewer)
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                openLink(release.url);
              },
              child: Text(s.updateOpen),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SettingsTile(
      icon: 'settings.check_updates',
      title: s.checkUpdates,
      subtitle: s.checkUpdatesSub,
      trailing: _checking
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : null,
      onTap: _checking ? null : _check,
    );
  }
}
