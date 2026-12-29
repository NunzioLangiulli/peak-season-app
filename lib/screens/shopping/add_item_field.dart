import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/food_repository.dart';
import '../../data/seasonality_resolver.dart';
import '../../l10n/strings.dart';
import '../../models/app_enums.dart';
import '../../models/food_item.dart';
import '../../providers/home_controller.dart';
import '../../providers/library_controller.dart';
import '../../providers/settings_controller.dart';
import '../../theme/icon_service.dart';
import '../../widgets/food_image.dart';
import '../../widgets/seasonality_three_dots.dart';

/// "+ Add Product": searches the database and adds without leaving the list.
class AddItemField extends StatefulWidget {
  const AddItemField({super.key});

  @override
  State<AddItemField> createState() => _AddItemFieldState();
}

class _AddItemFieldState extends State<AddItemField> {
  static const _maxResults = 6;

  final _text = TextEditingController();

  LibraryController get _library => context.read<LibraryController>();
  FoodDatabase get _db => context.read<FoodDatabase>();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// Products not yet on the list, best name match first as in the Home
  /// search ("riso" → Riso).
  List<FoodItem> _results(List<String> onList, AppLanguage lang) {
    final query = normalizeForSearch(_text.text);
    if (query.isEmpty) return const [];
    final found = [
      for (final i in _db.items)
        if (!onList.contains(i.id) && i.matches(query)) (item: i, rank: i.searchRank(query)),
    ]..sort((a, b) {
        final byRank = a.rank.compareTo(b.rank);
        return byRank != 0 ? byRank : a.item.sortName(lang).compareTo(b.item.sortName(lang));
      });
    return [for (final f in found.take(_maxResults)) f.item];
  }

  void _clear() => setState(_text.clear);

  void _addProduct(FoodItem item) {
    HapticFeedback.selectionClick();
    _library.toggleShopping(item.id);
  }

  void _addCustom() {
    HapticFeedback.selectionClick();
    _library.addCustomItem(_text.text);
    _clear();
  }

  /// Enter adds what was typed as a free item, unless it is exactly a product's name.
  void _submit(AppLanguage lang) {
    final query = normalizeForSearch(_text.text);
    if (query.isEmpty) return;
    final exact = _db.items.where((i) => i.sortName(lang) == query).firstOrNull;
    if (exact == null) return _addCustom();
    if (!_library.isInShoppingList(exact.id)) _library.toggleShopping(exact.id);
    _clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.lang;
    final primary = Theme.of(context).colorScheme.primary;
    final onList = context.select<LibraryController, List<String>>((l) => l.shoppingListIds);
    final resolver = context.select<SettingsController, SeasonalityResolver>((st) => st.resolver);
    final month = context.select<HomeController, int>((h) => h.currentMonth);
    final typed = _text.text.trim();
    return Column(
      children: [
        TextField(
          controller: _text,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(lang),
          decoration: InputDecoration(
            hintText: s.addFoodHint,
            prefixIcon: const Icon(Icons.add_rounded),
            suffixIcon: _text.text.isEmpty
                ? null
                : IconButton(icon: const Icon(Icons.close_rounded), onPressed: _clear),
            filled: true,
            isDense: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
          ),
        ),
        for (final item in _results(onList, lang))
          ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            leading: FoodThumb(item: item, size: 36, radius: 8),
            title: Text(item.name.of(lang)),
            subtitle: Text(s.category(item.category)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SeasonalityThreeDots(calendar: resolver.resolve(item), month: month),
                IconButton(
                  tooltip: s.addToList,
                  icon: const SlotIcon('shopping.add_item'),
                  color: primary,
                  onPressed: () => _addProduct(item),
                ),
              ],
            ),
          ),
        if (typed.isNotEmpty)
          ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            leading: SizedBox.square(dimension: 36, child: Icon(Icons.edit_note_rounded, color: primary)),
            title: Text(s.addCustomItem(typed)),
            // "{section}" = the "Other Items" header, in bold.
            subtitle: Text.rich(
              TextSpan(
                children: [
                  for (final (i, part) in s.customItemSub.split('{section}').indexed) ...[
                    if (i > 0)
                      TextSpan(
                        text: s.otherItemsHeader,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    TextSpan(text: part),
                  ],
                ],
              ),
            ),
            onTap: _addCustom,
          ),
      ],
    );
  }
}
