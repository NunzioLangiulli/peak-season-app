import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/app_enums.dart';
import '../../models/food_item.dart';
import '../../models/glossary.dart';
import '../../providers/detail_layout_controller.dart';
import '../../widgets/source_link_tile.dart';
import 'detail_section_card.dart';

/// Sources and useful links.
class LinksSection extends StatelessWidget {
  const LinksSection({super.key, required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.lang;
    final links = item.raw.list('sources_by_topic.useful_links').whereType<Map>().toList();
    // The technical note on how the seasonal curve was built
    // (seasonality.curve_basis) stays in the database but is not shown:
    // it read like an internal note.
    if (links.isEmpty) return const SizedBox.shrink();
    return DetailSectionCard(
      id: DetailSection.links,
      title: s.secLinks,
      helpIds: const ['useful_links'],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final l in links) _SourceTile(link: l, lang: lang)],
      ),
    );
  }
}

/// Row of a useful link ("Topic - Source"): the topic in bold,
/// the source underneath in grey.
class _SourceTile extends StatelessWidget {
  const _SourceTile({required this.link, required this.lang});
  final Map link;
  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    final full = LocalizedText.fromJson(link['title']).of(lang);
    final cut = full.lastIndexOf(' - ');
    return SourceLinkTile(
      title: cut > 0 ? full.substring(0, cut) : full,
      subtitle: cut > 0 ? full.substring(cut + 3) : '',
      url: link['url'] as String?,
      sourceKey: link['source_key'] as String?,
      favicon: link['favicon'] as String?,
    );
  }
}
