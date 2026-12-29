import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../models/app_enums.dart';
import '../../providers/settings_controller.dart';
import '../../theme/app_backdrop.dart';
import '../../theme/icon_service.dart';
import '../../widgets/option_heading.dart';

/// Language, theme, frosted glass and background tints.
class AppearanceSettings extends StatelessWidget {
  const AppearanceSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final st = context.watch<SettingsController>();
    final labels = Theme.of(context).textTheme.labelMedium;
    const side = EdgeInsets.symmetric(horizontal: 20);
    ButtonSegment<ThemeMode> theme(ThemeMode mode, String icon, String label) =>
        ButtonSegment(value: mode, icon: SlotIcon(icon), label: Text(label));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OptionHeading(s.language),
        Padding(
          padding: side,
          child: SegmentedButton<AppLanguage>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: AppLanguage.it, label: Text('Italiano')),
              ButtonSegment(value: AppLanguage.en, label: Text('English')),
            ],
            selected: {st.language},
            onSelectionChanged: (v) => st.setLanguage(v.first),
          ),
        ),
        OptionHeading(s.theme),
        Padding(
          padding: side,
          child: SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: [
              theme(ThemeMode.light, 'settings.theme.light', s.themeLight),
              theme(ThemeMode.dark, 'settings.theme.dark', s.themeDark),
              theme(ThemeMode.system, 'settings.theme.system', s.themeSystem),
            ],
            selected: {st.themeMode},
            onSelectionChanged: (v) => st.setThemeMode(v.first),
          ),
        ),
        OptionHeading(s.frostTitle, sub: s.frostSub),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Text(s.frostNone, style: labels),
              Expanded(
                child: Slider(
                  value: st.frost,
                  divisions: 10,
                  label: '${(st.frost * 100).round()}%',
                  onChanged: st.setFrost,
                ),
              ),
              Text(s.frostStrong, style: labels),
            ],
          ),
        ),
        OptionHeading(s.paletteTitle),
        Padding(
          padding: side,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final p in BackdropPalette.values)
                ChoiceChip(
                  selected: st.palette == p,
                  onSelected: (_) => st.setPalette(p),
                  avatar: _PaletteSwatch(palette: p, top: st.customTop, bottom: st.customBottom),
                  label: Text(s.paletteName(p)),
                ),
            ],
          ),
        ),
        // Custom palette: base colour (top) and secondary colour (bottom)
        if (st.palette == BackdropPalette.custom) ...[
          _ColorRow(
            label: s.paletteTopColor,
            value: st.customTop,
            onChanged: (c) => st.setCustomColors(top: c),
          ),
          _ColorRow(
            label: s.paletteBottomColor,
            value: st.customBottom,
            onChanged: (c) => st.setCustomColors(bottom: c),
          ),
        ],
      ],
    );
  }
}

/// Two-colour dot showing the tints of a palette.
class _PaletteSwatch extends StatelessWidget {
  const _PaletteSwatch({required this.palette, required this.top, required this.bottom});
  final BackdropPalette palette;
  final int top;
  final int bottom;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = BackdropColors.of(palette, false, customTop: top, customBottom: bottom);
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        gradient: c == null ? null : LinearGradient(colors: [c.first, c.second], stops: const [0.5, 0.5]),
        color: c == null ? (dark ? Colors.black : const Color(0xFFF3F5EE)) : null,
      ),
    );
  }
}

/// Row of colour dots to pick one colour of the custom palette.
class _ColorRow extends StatelessWidget {
  const _ColorRow({required this.label, required this.value, required this.onChanged});
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  /// Choices: one colour per hue, the app softens them for the background.
  static const colors = <int>[
    0xFF66BB6A,
    0xFF9CCC65,
    0xFF4DB6AC,
    0xFF4DD0E1,
    0xFF64B5F6,
    0xFF7986CB,
    0xFF9575CD,
    0xFFF06292,
    0xFFE57373,
    0xFFFFB74D,
    0xFFFFD54F,
    0xFFA1887F,
    0xFF90A4AE,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in colors)
                Semantics(
                  button: true,
                  selected: c == value,
                  child: GestureDetector(
                    onTap: () => onChanged(c),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: Border.all(color: c == value ? cs.onSurface : Colors.transparent, width: 2.5),
                      ),
                      child: c == value ? const Icon(Icons.check_rounded, size: 18, color: Colors.white) : null,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
