import 'package:material_ui/material_ui.dart';

import '../../theme/app_backdrop.dart';
import '../../theme/icon_service.dart';
import '../../widgets/link_text.dart';
import '../../widgets/source_badge.dart';

/// Row of the Settings: icon, title, subtitle and what the tap does.
class SettingsTile extends StatelessWidget {
  const SettingsTile({super.key, required this.icon, required this.title, this.subtitle, this.trailing, this.onTap})
    : page = null,
      url = null;

  /// Opens [page].
  const SettingsTile.page({super.key, required this.icon, required this.title, this.subtitle, required this.page})
    : trailing = const Icon(Icons.chevron_right_rounded),
      onTap = null,
      url = null;

  /// Opens a GitHub repository in the browser.
  const SettingsTile.repository({super.key, required this.title, this.subtitle, required this.url})
    : icon = null,
      trailing = const Icon(Icons.open_in_new_rounded, size: 20),
      onTap = null,
      page = null;

  /// Icon slot (IconService); null = GitHub logo.
  final String? icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Widget? page;
  final String? url;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
    leading: icon == null ? const SourceBadge(sourceKey: 'github', size: 26) : SlotIcon(icon!),
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing: trailing,
    onTap: switch ((page, url)) {
      (final page?, _) => () => Navigator.of(context).push(AppPageRoute(builder: (_) => page)),
      (_, final url?) => () => openLink(url),
      _ => onTap,
    },
  );
}
