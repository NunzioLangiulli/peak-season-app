import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [url] in the phone's browser.
Future<bool> openLink(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

/// External link: opens the phone's browser (the app stays offline, links
/// are only for those who want to dig deeper into the sources).
class LinkText extends StatelessWidget {
  const LinkText({super.key, required this.label, this.url, this.style});

  final String label;
  final String? url;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final base = style ?? Theme.of(context).textTheme.bodySmall;
    if (url == null) return Text(label, style: base);
    return InkWell(
      onTap: () => openLink(url!),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: base?.copyWith(color: cs.primary, decoration: TextDecoration.underline),
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.open_in_new_rounded, size: 14, color: cs.primary),
        ],
      ),
    );
  }
}
