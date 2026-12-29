import 'package:material_ui/material_ui.dart';

/// Heading of a group of options: title, optional subtitle and "?". Shared
/// by Settings and the first-launch screen.
class OptionHeading extends StatelessWidget {
  const OptionHeading(this.text, {super.key, this.sub, this.help, this.padding = settingsPadding});

  final String text;
  final String? sub;
  final Widget? help;
  final EdgeInsets padding;

  static const settingsPadding = EdgeInsets.fromLTRB(20, 24, 20, 8);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: text),
                if (help != null) WidgetSpan(alignment: PlaceholderAlignment.middle, child: help!),
              ],
            ),
            style: theme.textTheme.titleSmall?.copyWith(color: cs.primary),
          ),
          if (sub != null) ...[
            const SizedBox(height: 2),
            Text(sub!, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }
}
