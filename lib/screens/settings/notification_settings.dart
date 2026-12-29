import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../models/notification_prefs.dart';
import '../../providers/settings_controller.dart';
import '../../widgets/option_heading.dart';
import '../../widgets/radio_options.dart';
import 'settings_tile.dart';

/// "Entering peak season" alert, shopping mode and storage notification.
class NotificationSettings extends StatelessWidget {
  const NotificationSettings({super.key});

  /// Options aligned with the texts of the tiles above them.
  static const _radioPadding = EdgeInsets.only(left: 52, right: 12);

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final st = context.watch<SettingsController>();
    final labels = Theme.of(context).textTheme.labelLarge;
    Widget toggle(String title, String subtitle, bool value, ValueChanged<bool> onChanged) => SwitchListTile(
      contentPadding: const EdgeInsets.only(left: 72, right: 20),
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OptionHeading(s.notifications),
        SettingsTile(icon: 'settings.notifications', title: s.peakNotif, subtitle: s.peakNotifSub),
        RadioOptions(
          values: PeakNotifMode.values,
          selected: st.peakNotifMode,
          onChanged: st.setPeakNotifMode,
          title: s.peakNotifMode,
          dense: true,
          padding: _radioPadding,
        ),
        const Divider(indent: 20, endIndent: 20, height: 24),
        SettingsTile(icon: 'settings.shopping_mode', title: s.shoppingModeTitle, subtitle: s.shoppingModeSub),
        Padding(
          padding: const EdgeInsets.fromLTRB(72, 4, 20, 0),
          child: Text(s.shoppingModeListOption, style: labels),
        ),
        RadioOptions(
          values: ShoppingNotifListMode.values,
          selected: st.shoppingListMode,
          onChanged: st.setShoppingListMode,
          title: s.shoppingModeListMode,
          dense: true,
          padding: _radioPadding,
        ),
        toggle(s.shoppingOtherItems, s.shoppingOtherItemsSub, st.shoppingShowOtherItems, st.setShoppingShowOtherItems),
        toggle(s.shoppingFullList, s.shoppingFullListSub, st.shoppingFullList, st.setShoppingFullList),
        toggle(
          s.storageAfterShopping,
          s.storageAfterShoppingSub,
          st.storageTipsAfterShopping,
          st.setStorageTipsAfterShopping,
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          child: st.storageTipsAfterShopping
              ? _StorageTipsDelay(minutes: st.storageTipsDelay, onChanged: st.setStorageTipsDelay)
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// When the storage notification arrives: at once, or after some minutes.
class _StorageTipsDelay extends StatelessWidget {
  const _StorageTipsDelay({required this.minutes, required this.onChanged});
  final int minutes;
  final ValueChanged<int> onChanged;

  static const _defaultDelay = 15;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(72, 0, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.storageTipsWhen, style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: false, label: Text(s.storageTipsNow)),
              ButtonSegment(value: true, label: Text(s.storageTipsLater)),
            ],
            selected: {minutes > 0},
            onSelectionChanged: (v) => onChanged(v.first ? _defaultDelay : 0),
          ),
          if (minutes > 0) ...[
            const SizedBox(height: 8),
            _DelayPicker(minutes: minutes, onChanged: onChanged),
            Text(
              s.storageTipsDelayNote,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Free delay of the storage notification: − / + and slider (1-120 min).
class _DelayPicker extends StatelessWidget {
  const _DelayPicker({required this.minutes, required this.onChanged});
  final int minutes;
  final ValueChanged<int> onChanged;

  static const _max = 120;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    return Row(
      children: [
        IconButton.filledTonal(
          visualDensity: VisualDensity.compact,
          onPressed: minutes > 1 ? () => onChanged(minutes - 1) : null,
          icon: const Icon(Icons.remove_rounded, size: 18),
        ),
        SizedBox(
          width: 76,
          child: Text(s.minutesShort(minutes), textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        ),
        IconButton.filledTonal(
          visualDensity: VisualDensity.compact,
          onPressed: minutes < _max ? () => onChanged(minutes + 1) : null,
          icon: const Icon(Icons.add_rounded, size: 18),
        ),
        Expanded(
          child: Slider(
            value: minutes.toDouble(),
            min: 1,
            max: _max.toDouble(),
            divisions: _max - 1,
            label: s.minutesShort(minutes),
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
      ],
    );
  }
}
