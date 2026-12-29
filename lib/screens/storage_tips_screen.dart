import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/food_repository.dart';
import '../l10n/strings.dart';
import '../models/food_item.dart';
import '../models/glossary.dart';
import '../providers/library_controller.dart';
import '../widgets/food_actions.dart';
import '../widgets/food_image.dart';
import '../widgets/storage_summary.dart';
import '../theme/icon_service.dart';
import '../widgets/detail_parts.dart';
import '../theme/screen_edges.dart';

/// Ethylene conflicts among the given products: for each harmful product
/// (producer), the shopping items to keep away from it. Database rule
/// (`metadata.ethylene_rules`): pair A-B only if B is in
/// `keep_away_from` of A (strong producers), not from `produces_ethylene` alone.
/// Sorted by number of products involved.
List<EthyleneConflict> ethyleneConflicts(List<FoodItem> items) {
  final byProducer = <FoodItem, List<FoodItem>>{};
  for (final sensitive in items) {
    final away = sensitive.raw.list('ripening_and_storage.ethylene_compatibility.keep_away_from').toSet();
    for (final producer in items) {
      if (producer != sensitive && away.contains(producer.id)) (byProducer[producer] ??= []).add(sensitive);
    }
  }
  return [for (final MapEntry(:key, :value) in byProducer.entries) (producer: key, sensitive: value)]
    ..sort((x, y) => y.sensitive.length.compareTo(x.sensitive.length));
}

typedef EthyleneConflict = ({FoodItem producer, List<FoodItem> sensitive});

/// "How to Store Them" — I'm back home with the bags: where does each
/// thing go? Opens from the Shopping List or from the after-shopping notification.
class StorageTipsScreen extends StatelessWidget {
  const StorageTipsScreen({super.key});

  static const _locations = ['frigorifero', 'temperatura_ambiente', 'luogo_fresco_buio'];

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final byId = context.read<FoodDatabase>().byId;
    final ids = context.select<LibraryController, List<String>>((l) => l.shoppingListIds);
    final items = [for (final id in ids) ?byId[id]];
    final conflicts = ethyleneConflicts(items);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(s.storageTipsTitle), centerTitle: true),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 0, 16, safeBottomPadding(context)),
        children: [
          Text(s.storageGuideIntro, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(s.storageTipsEmptyList, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
            ),
          // --- 1. Ethylene incompatibilities in the shopping -----------------
          if (conflicts.isNotEmpty) ...[const SizedBox(height: 14), _EthyleneAlert(conflicts: conflicts)],
          // --- 2. Sorting by location -----------------------------------------
          for (final location in _locations)
            if (items.where((i) => i.primaryLocation == location).toList() case final group when group.isNotEmpty) ...[
              _GroupHeader(location: location, count: group.length),
              for (final item in group) _TipCard(item: item, initiallyExpanded: true),
            ],
          // --- 3. The whole database ------------------------------------------
          const SizedBox(height: 20),
          Text(s.storageSearchAll, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            s.storageSearchAllSub,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          const _StorageSearch(),
        ],
      ),
    );
  }
}

/// Search among the products that are not on the list. It keeps its own
/// text, so typing does not touch the rest of the page.
class _StorageSearch extends StatefulWidget {
  const _StorageSearch();

  @override
  State<_StorageSearch> createState() => _StorageSearchState();
}

class _StorageSearchState extends State<_StorageSearch> {
  static const _maxResults = 20;

  String _query = '';

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.lang;
    final onList = context.select<LibraryController, List<String>>((l) => l.shoppingListIds);
    final query = normalizeForSearch(_query);
    final results = [
      if (query.isNotEmpty)
        for (final i in context.read<FoodDatabase>().items)
          if (!onList.contains(i.id) && i.matches(query)) i,
    ]..sort((a, b) => a.name.of(lang).compareTo(b.name.of(lang)));
    final single = results.length == 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: s.storageTipsSearch,
            prefixIcon: const SlotIcon('home.search'),
            filled: true,
            isDense: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 10),
        for (final item in results.take(_maxResults))
          // the only result opens by itself
          _TipCard(key: ValueKey((item.id, single)), item: item, initiallyExpanded: single, showGroup: true),
      ],
    );
  }
}

class _EthyleneAlert extends StatelessWidget {
  const _EthyleneAlert({required this.conflicts});
  final List<EthyleneConflict> conflicts;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.lang;
    final theme = Theme.of(context);
    const amber = Color(0xFFFFB300);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 14),
      decoration: BoxDecoration(
        color: amber.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: amber.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SlotIcon('storage.ethylene_alert', color: Color(0xFFB27C00)),
              const SizedBox(width: 8),
              Expanded(
                child: TextWithHelp(
                  s.ethyleneAlertTitle,
                  helpIds: const ['ethylene', 'keep_away_from'],
                  helpSize: 18,
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(s.ethyleneAlertIntro, style: theme.textTheme.bodySmall),
          for (final c in conflicts)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: c.producer.name.of(lang),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    TextSpan(text: ' ${s.ethyleneReleases} '),
                    TextSpan(
                      text: c.sensitive.map((i) => i.name.of(lang)).join(', '),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                style: theme.textTheme.bodyMedium,
              ),
            ),
        ],
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.location, required this.count});
  final String location;
  final int count;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 8),
      child: Row(
        children: [
          SlotIcon(storageSlot(location), color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: TextWithHelp(
              '${s.storageGroup(location)} ($count)',
              field: 'ripening_and_storage.home_storage',
              helpSize: 18,
              style: theme.textTheme.titleMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({super.key, required this.item, this.initiallyExpanded = false, this.showGroup = false});
  final FoodItem item;
  final bool initiallyExpanded;
  final bool showGroup;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.lang;
    final theme = Theme.of(context);
    final loc = item.primaryLocation;
    final chilling = item.raw.at('$_chilling.susceptible') == true;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.fromLTRB(10, 4, 12, 4),
          leading: FoodThumb(item: item, size: 48, radius: 10),
          title: Text(item.name.of(lang), style: theme.textTheme.titleMedium),
          subtitle: Text(
            showGroup ? '${s.storageGroup(loc)} · ${item.cardShortStorage.of(lang)}' : item.cardShortStorage.of(lang),
            style: theme.textTheme.bodySmall,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Same content as "Buying, Ripening and Storage" on the product page,
            // but storage first (where it goes is what matters after shopping),
            // then ripening, separated by a divider.
            RipeningStorageBlock(
              item: item,
              storageFirst: true,
              callout: loc == 'temperatura_ambiente' && chilling ? _ChillingAlert(item: item) : null,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => FoodNavigation.openDetail(context, item),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(s.openFullSheet),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _chilling = 'ripening_and_storage.postharvest_physiology.chilling_injury';

/// Why the product must stay out of the fridge: critical temperature and
/// symptoms of chilling injury.
class _ChillingAlert extends StatelessWidget {
  const _ChillingAlert({required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF1E88E5);
    final temperature = item.raw.number('$_chilling.critical_temperature_c');
    final symptoms = item.raw.text('$_chilling.symptoms').of(context.lang);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: blue.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SlotIcon('storage.chilling_injury', size: 18, color: blue),
          const SizedBox(width: 8),
          Expanded(
            child: TextWithHelp(
              '${context.s.chillingAlert(temperature == null ? null : _number(temperature))} $symptoms',
              helpIds: const ['chilling_injury'],
              style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  static String _number(num v) => v % 1 == 0 ? '${v.round()}' : '$v';
}
