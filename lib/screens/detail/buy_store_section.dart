import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/food_item.dart';
import '../../models/glossary.dart';
import '../../providers/detail_layout_controller.dart';
import '../../widgets/detail_parts.dart';
import '../../widgets/storage_summary.dart';
import 'detail_section_card.dart';

/// How to choose it, then ripening and storage.
class BuyStoreSection extends StatelessWidget {
  const BuyStoreSection({super.key, required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.lang;
    return DetailSectionCard(
      id: DetailSection.buyStore,
      title: s.secBuyStore,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SubHeading(s.whatToLookFor, icon: 'detail.how_to_choose'),
          Para(item.raw.text('buying_guide.detailed_selection').of(lang)),
          const Divider(height: 28),
          RipeningStorageBlock(item: item),
        ],
      ),
    );
  }
}
